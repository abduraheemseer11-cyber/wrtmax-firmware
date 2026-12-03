/*
 * wrtmax-guard - WrtMax Firmware Solutions
 *  1. switch port monitor: polls swconfig MIB error/collision counters and
 *     disables a port that floods corrupted frames.
 *  2. idle eco-mode: 0 Wi-Fi clients for N minutes -> lower TX power, flush
 *     caches; restores TX power within ~1 s of a client joining.
 *  3. long idle: runs spectrum-scan.sh and autoupgrade.sh once.
 *  4. writes real-time metrics to /tmp/wrtmax-metrics.json
 * Config is read from UCI (via the uci CLI) at start and on SIGHUP.
 */
#define _GNU_SOURCE
#include <ctype.h>
#include <dirent.h>
#include <errno.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <syslog.h>
#include <time.h>
#include <unistd.h>

#define MAX_PORTS 8
#define MAX_IF 8
#define METRICS "/tmp/wrtmax-metrics.json"

struct cfg {
	char sw[32];
	int poll, err_thr, err_cons, recover_min, client_iv;
	int eco_on, eco_after, scan_after, eco_db;
	int uplink, cpu;
};

struct port {
	int present, disabled, strikes, link;
	unsigned long long last;
	long delta;
	time_t disabled_at;
};

static struct cfg C;
static struct port P[MAX_PORTS];
static volatile sig_atomic_t g_reload = 0, g_quit = 0;

struct wif { char name[32]; int base_mbm; int eco; };
static struct wif W[MAX_IF];
static int nW;

static time_t now_s(void)
{
	struct timespec ts;
	clock_gettime(CLOCK_MONOTONIC, &ts);
	return ts.tv_sec;
}

/* run a command, capture up to n-1 bytes of stdout */
static int run_cap(const char *cmd, char *out, size_t n)
{
	FILE *f = popen(cmd, "r");
	size_t len = 0;
	if (!f)
		return -1;
	while (len + 1 < n) {
		size_t r = fread(out + len, 1, n - 1 - len, f);
		if (r == 0)
			break;
		len += r;
	}
	out[len] = 0;
	return pclose(f);
}

/* safe: only ever called with strings built by this program, never user input */
static void uci_get(const char *key, char *dst, size_t n, const char *def)
{
	char cmd[160], buf[128];
	snprintf(cmd, sizeof cmd, "uci -q get %s 2>/dev/null", key);
	if (run_cap(cmd, buf, sizeof buf) != 0 || !buf[0]) {
		snprintf(dst, n, "%s", def);
		return;
	}
	buf[strcspn(buf, "\r\n")] = 0;
	snprintf(dst, n, "%.*s", (int)n - 1, buf);
}

static int uci_int(const char *key, int def)
{
	char d[16], v[32];
	snprintf(d, sizeof d, "%d", def);
	uci_get(key, v, sizeof v, d);
	return atoi(v);
}

static void load_cfg(void)
{
	uci_get("wrtmax.guard.switch", C.sw, sizeof C.sw, "switch0");
	/* switch name goes into a shell command: keep it strictly alnum */
	for (char *p = C.sw; *p; p++)
		if (!isalnum((unsigned char)*p))
			snprintf(C.sw, sizeof C.sw, "switch0");
	C.poll = uci_int("wrtmax.guard.poll_interval", 10);
	C.err_thr = uci_int("wrtmax.guard.err_threshold", 200);
	C.err_cons = uci_int("wrtmax.guard.err_consecutive", 3);
	C.recover_min = uci_int("wrtmax.guard.recover_minutes", 0);
	C.client_iv = uci_int("wrtmax.guard.client_check_interval", 600);
	C.eco_on = uci_int("wrtmax.guard.eco_enabled", 1);
	C.eco_after = uci_int("wrtmax.guard.eco_after_minutes", 240) * 60;
	C.scan_after = uci_int("wrtmax.guard.scan_after_minutes", 360) * 60;
	C.eco_db = uci_int("wrtmax.guard.eco_reduce_db", 3);
	C.uplink = uci_int("wrtmax.main.uplink_port", 4);
	C.cpu = uci_int("wrtmax.main.cpu_port", 6);
	if (C.poll < 2) C.poll = 2;
	if (C.client_iv < 10) C.client_iv = 10;
	if (C.err_cons < 1) C.err_cons = 1;
}

/* ---------- switch port monitor ---------- */

static int swconfig_port_ok(int p)
{
	char cmd[128], buf[64];
	snprintf(cmd, sizeof cmd, "swconfig dev %s port %d get link 2>/dev/null", C.sw, p);
	if (run_cap(cmd, buf, sizeof buf) != 0)
		return 0;
	return buf[0] != 0;
}

static void probe_ports(void)
{
	for (int p = 0; p < MAX_PORTS; p++) {
		P[p].present = swconfig_port_ok(p);
		P[p].last = 0;
	}
}

static int port_link(int p)
{
	char cmd[128], buf[128];
	snprintf(cmd, sizeof cmd, "swconfig dev %s port %d get link 2>/dev/null", C.sw, p);
	if (run_cap(cmd, buf, sizeof buf) != 0)
		return 0;
	return strstr(buf, "link:up") != NULL;
}

/* sum every MIB counter that looks like an error / collision / CRC counter */
static unsigned long long port_err_total(int p)
{
	char cmd[128], buf[4096];
	unsigned long long sum = 0;
	snprintf(cmd, sizeof cmd, "swconfig dev %s port %d get mib 2>/dev/null", C.sw, p);
	if (run_cap(cmd, buf, sizeof buf) != 0)
		return 0;
	for (char *line = strtok(buf, "\n"); line; line = strtok(NULL, "\n")) {
		char low[160];
		size_t i;
		for (i = 0; line[i] && i < sizeof low - 1; i++)
			low[i] = tolower((unsigned char)line[i]);
		low[i] = 0;
		if (strstr(low, "good"))
			continue;
		if (strstr(low, "err") || strstr(low, "collision") ||
		    strstr(low, "fcs") || strstr(low, "crc") || strstr(low, "align")) {
			char *c = strpbrk(line, ":=");
			if (c)
				sum += strtoull(c + 1, NULL, 10);
		}
	}
	return sum;
}

static void disable_port(int p)
{
	char cmd[128];
	snprintf(cmd, sizeof cmd, "swconfig dev %s port %d set disable 1 2>/dev/null", C.sw, p);
	int rc = system(cmd);
	P[p].disabled = 1;
	P[p].disabled_at = now_s();
	syslog(LOG_ALERT, "port %d flooded corrupted frames - disabled (rc=%d)", p, rc);
}

static void enable_port(int p)
{
	char cmd[128];
	snprintf(cmd, sizeof cmd, "swconfig dev %s port %d set disable 0 2>/dev/null", C.sw, p);
	if (system(cmd) != 0)
		syslog(LOG_WARNING, "port %d re-enable failed", p);
	P[p].disabled = 0;
	P[p].strikes = 0;
	P[p].last = 0;
	syslog(LOG_NOTICE, "port %d re-enabled", p);
}

static void check_ports(void)
{
	for (int p = 0; p < MAX_PORTS; p++) {
		if (!P[p].present)
			continue;
		if (P[p].disabled) {
			if (C.recover_min > 0 &&
			    now_s() - P[p].disabled_at >= C.recover_min * 60)
				enable_port(p);
			continue;
		}
		P[p].link = port_link(p);
		unsigned long long t = port_err_total(p);
		P[p].delta = P[p].last ? (long)(t - P[p].last) : 0;
		if (t < P[p].last)
			P[p].delta = 0; /* counter wrapped / reset */
		P[p].last = t;
		/* never touch the CPU port or the uplink */
		if (p == C.cpu || p == C.uplink)
			continue;
		if (P[p].delta > C.err_thr) {
			if (++P[p].strikes >= C.err_cons)
				disable_port(p);
		} else {
			P[p].strikes = 0;
		}
	}
}

/* ---------- wifi helpers ---------- */

static void list_wifs(void)
{
	DIR *d = opendir("/sys/class/net");
	struct dirent *e;
	char path[300];
	nW = 0;
	if (!d)
		return;
	while ((e = readdir(d)) && nW < MAX_IF) {
		if (e->d_name[0] == '.')
			continue;
		snprintf(path, sizeof path, "/sys/class/net/%s/phy80211", e->d_name);
		if (access(path, F_OK) != 0)
			continue;
		/* skip anything with odd chars, names go into shell commands */
		int ok = 1;
		for (char *p = e->d_name; *p; p++)
			if (!isalnum((unsigned char)*p) && *p != '-' && *p != '_' && *p != '.')
				ok = 0;
		if (!ok)
			continue;
		int known = 0;
		for (int i = 0; i < nW; i++)
			if (!strcmp(W[i].name, e->d_name))
				known = 1;
		if (!known) {
			memset(&W[nW], 0, sizeof W[nW]);
			snprintf(W[nW].name, sizeof W[nW].name, "%.*s", (int)sizeof W[nW].name - 1, e->d_name);
			nW++;
		}
	}
	closedir(d);
}

static int count_clients(void)
{
	int total = 0;
	char cmd[96], buf[4096];
	for (int i = 0; i < nW; i++) {
		snprintf(cmd, sizeof cmd, "iwinfo %s assoclist 2>/dev/null", W[i].name);
		if (run_cap(cmd, buf, sizeof buf) < 0)
			continue;
		for (char *l = strtok(buf, "\n"); l; l = strtok(NULL, "\n"))
			if (strlen(l) > 17 && l[2] == ':' && l[5] == ':' && isxdigit((unsigned char)l[0]))
				total++;
	}
	return total;
}

static int cur_txpower_mbm(const char *ifn)
{
	char cmd[96], buf[1024];
	snprintf(cmd, sizeof cmd, "iwinfo %s info 2>/dev/null", ifn);
	if (run_cap(cmd, buf, sizeof buf) < 0)
		return -1;
	char *t = strstr(buf, "Tx-Power:");
	if (!t)
		return -1;
	return atoi(t + 9) * 100;
}

static void set_txpower(const char *ifn, int mbm)
{
	char cmd[128];
	snprintf(cmd, sizeof cmd, "iw dev %s set txpower fixed %d 2>/dev/null", ifn, mbm);
	if (system(cmd) != 0)
		syslog(LOG_WARNING, "%s: txpower change not accepted by driver", ifn);
}

static int g_eco = 0;

static void eco_apply(void)
{
	list_wifs();
	for (int i = 0; i < nW; i++) {
		if (!W[i].eco) {
			W[i].base_mbm = cur_txpower_mbm(W[i].name);
			if (W[i].base_mbm <= 0)
				continue;
		}
		int target = W[i].base_mbm - C.eco_db * 100;
		if (target < 300)
			target = 300;
		set_txpower(W[i].name, target);
		W[i].eco = 1;
	}
	g_eco = 1;
}

static void eco_restore(void)
{
	for (int i = 0; i < nW; i++)
		if (W[i].eco && W[i].base_mbm > 0) {
			set_txpower(W[i].name, W[i].base_mbm);
			W[i].eco = 0;
		}
	g_eco = 0;
	syslog(LOG_NOTICE, "client connected - TX power restored");
}

static void flush_memory(void)
{
	FILE *f;
	sync();
	if ((f = fopen("/proc/sys/vm/drop_caches", "w"))) {
		fputs("3\n", f);
		fclose(f);
	}
	if (system("ip neigh flush all >/dev/null 2>&1") != 0)
		syslog(LOG_WARNING, "neighbour flush failed");
}

/* ---------- metrics ---------- */

static int cpu_pct(void)
{
	static unsigned long long pt, pi;
	unsigned long long u, n, s, i, w, q, sq, t, idle;
	FILE *f = fopen("/proc/stat", "r");
	int pct = 0;
	if (!f)
		return 0;
	if (fscanf(f, "cpu %llu %llu %llu %llu %llu %llu %llu", &u, &n, &s, &i, &w, &q, &sq) == 7) {
		t = u + n + s + i + w + q + sq;
		idle = i + w;
		if (pt && t > pt)
			pct = (int)(100 - (idle - pi) * 100 / (t - pt));
		pt = t;
		pi = idle;
	}
	fclose(f);
	return pct;
}

static int read_temp_mc(void)
{
	static const char *pat[] = {
		"/sys/class/thermal/thermal_zone0/temp",
		"/sys/class/hwmon/hwmon0/temp1_input",
		"/sys/class/hwmon/hwmon1/temp1_input", NULL };
	for (int i = 0; pat[i]; i++) {
		FILE *f = fopen(pat[i], "r");
		int v;
		if (f) {
			if (fscanf(f, "%d", &v) == 1) {
				fclose(f);
				return v;
			}
			fclose(f);
		}
	}
	return -1000000; /* no sensor on this SoC */
}

static void write_metrics(int clients, long idle_s)
{
	char tmp[] = METRICS ".tmp";
	FILE *f = fopen(tmp, "w");
	double l1 = 0, l5 = 0, l15 = 0;
	long mt = 0, mf = 0;
	FILE *x;
	char k[64];
	long v;
	if (!f)
		return;
	if ((x = fopen("/proc/loadavg", "r"))) {
		if (fscanf(x, "%lf %lf %lf", &l1, &l5, &l15) != 3)
			l1 = l5 = l15 = 0;
		fclose(x);
	}
	if ((x = fopen("/proc/meminfo", "r"))) {
		while (fscanf(x, "%63s %ld kB", k, &v) == 2) {
			if (!strcmp(k, "MemTotal:")) mt = v;
			if (!strcmp(k, "MemAvailable:")) mf = v;
		}
		fclose(x);
	}
	int tmc = read_temp_mc();
	fprintf(f, "{\"time\":%ld,\"cpu\":%d,\"load\":[%.2f,%.2f,%.2f],"
		   "\"mem_total_kb\":%ld,\"mem_avail_kb\":%ld,",
		(long)time(NULL), cpu_pct(), l1, l5, l15, mt, mf);
	if (tmc > -1000000)
		fprintf(f, "\"temp_c\":%.1f,", tmc / 1000.0);
	else
		fprintf(f, "\"temp_c\":null,");
	fprintf(f, "\"clients\":%d,\"idle_seconds\":%ld,\"eco\":%s,\"ports\":[",
		clients, idle_s, g_eco ? "true" : "false");
	int first = 1;
	for (int p = 0; p < MAX_PORTS; p++) {
		if (!P[p].present)
			continue;
		fprintf(f, "%s{\"port\":%d,\"link\":%s,\"err_delta\":%ld,\"disabled\":%s}",
			first ? "" : ",", p, P[p].link ? "true" : "false",
			P[p].delta, P[p].disabled ? "true" : "false");
		first = 0;
	}
	fprintf(f, "]}\n");
	fclose(f);
	rename(tmp, METRICS);
}

/* ---------- main loop ---------- */

static void on_sig(int s)
{
	if (s == SIGHUP) g_reload = 1; else g_quit = 1;
}

int main(void)
{
	time_t last_poll = 0, last_cli = 0, idle_since = -1;
	int clients = 0, scan_done = 0;

	openlog("wrtmax-guard", LOG_PID, LOG_DAEMON);
	signal(SIGHUP, on_sig);
	signal(SIGTERM, on_sig);
	signal(SIGINT, on_sig);
	signal(SIGPIPE, SIG_IGN);

	load_cfg();
	probe_ports();
	list_wifs();
	syslog(LOG_INFO, "started: switch=%s poll=%ds eco_after=%ds scan_after=%ds",
	       C.sw, C.poll, C.eco_after, C.scan_after);

	while (!g_quit) {
		time_t t = now_s();

		if (g_reload) {
			g_reload = 0;
			load_cfg();
			probe_ports();
		}

		if (t - last_poll >= C.poll) {
			last_poll = t;
			check_ports();
			write_metrics(clients, idle_since < 0 ? 0 : (long)(t - idle_since));
		}

		/* normal: every client_iv s; in eco mode: every second */
		if (C.eco_on && (g_eco || last_cli == 0 || t - last_cli >= C.client_iv)) {
			last_cli = t ? t : 1;
			list_wifs();
			clients = count_clients();
			if (clients > 0) {
				if (g_eco)
					eco_restore();
				idle_since = -1;
				scan_done = 0;
			} else {
				if (idle_since < 0)
					idle_since = t;
				long idle = t - idle_since;
				if (idle >= C.eco_after && !g_eco) {
					syslog(LOG_NOTICE, "idle %ld s - eco mode on", idle);
					eco_apply();
					flush_memory();
				}
				if (idle >= C.scan_after && !scan_done) {
					scan_done = 1;
					syslog(LOG_NOTICE, "idle %ld s - spectrum scan + update check", idle);
					if (system("/usr/libexec/wrtmax/spectrum-scan.sh") != 0)
						syslog(LOG_WARNING, "spectrum scan failed");
					if (system("/usr/libexec/wrtmax/autoupgrade.sh") != 0)
						syslog(LOG_WARNING, "update check failed");
					if (g_eco) { /* wifi reload reset the power */
						sleep(20);
						for (int i = 0; i < nW; i++)
							W[i].eco = 0;
						eco_apply();
					}
				}
			}
		}
		sleep(1);
	}
	if (g_eco)
		eco_restore();
	syslog(LOG_INFO, "stopped");
	return 0;
}
