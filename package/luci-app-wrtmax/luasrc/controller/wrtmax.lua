-- WrtMax LuCI controller (Lua, served through luci-compat)
module("luci.controller.wrtmax", package.seeall)

local ucimod = require("luci.model.uci")
local disp = require("luci.dispatcher")
local http = require("luci.http")
local sys  = require("luci.sys")
local json = require("luci.jsonc")
local fs   = require("nixio.fs")

function index()
	entry({"admin", "wrtmax"}, alias("admin", "wrtmax", "quicksetup"), _("WrtMax"), 1).index = true
	entry({"admin", "wrtmax", "quicksetup"}, template("wrtmax/quicksetup"), _("Quick Setup"), 1)
	entry({"admin", "wrtmax", "dashboard"},  template("wrtmax/dashboard"),  _("Dashboard"), 2)
	entry({"admin", "wrtmax", "apply"},        call("action_apply")).leaf = true
	entry({"admin", "wrtmax", "toggle_reset"}, call("action_toggle_reset")).leaf = true
	entry({"admin", "wrtmax", "metrics"},      call("action_metrics")).leaf = true
	-- Services menu entry (guard daemon settings, plain CBI model)
	entry({"admin", "services", "wrtmax-guard"}, cbi("wrtmax/guard"), _("WrtMax Guard"), 60)
end

-- ---------- validation ----------
local function is_ip(v)
	if not v then return false end
	local a, b, c, d = v:match("^(%d+)%.(%d+)%.(%d+)%.(%d+)$")
	if not a then return false end
	for _, n in ipairs({a, b, c, d}) do if tonumber(n) > 255 then return false end end
	return true
end

local function clean_text(v, maxlen)
	v = (v or ""):gsub("[%c]", "")          -- strip control chars / newlines
	return v:sub(1, maxlen or 64)
end

local function in_list(v, list)
	for _, x in ipairs(list) do if v == x then return true end end
	return false
end

local function fv(name) return http.formvalue(name) end

local function validate()
	local f, err = {}, nil
	f.mode = fv("mode")
	if not in_list(f.mode, {"pppoe", "ap", "wds", "mesh"}) then return nil, "Invalid mode" end

	f.ssid  = clean_text(fv("ssid"), 32)
	f.wpass = clean_text(fv("wpass"), 63)
	if f.wpass ~= "" and #f.wpass < 8 then return nil, "Wi-Fi password must be at least 8 characters" end
	if f.ssid == "" then f.ssid = "AbduRaheem" end
	if #f.ssid > 26 then return nil, "SSID too long (max 26 characters, room is kept for _GuestN)" end

	if f.mode == "pppoe" then
		f.wan_if       = clean_text(fv("wan_if"), 20)
		if f.wan_if ~= "" and not f.wan_if:match("^[%w%.%-_]+$") then return nil, "Invalid WAN interface" end
		f.pppoe_user   = clean_text(fv("pppoe_user"), 64)
		f.pppoe_pass   = clean_text(fv("pppoe_pass"), 64)
		f.dns          = clean_text(fv("dns"), 80)
		for v in f.dns:gmatch("[^,%s;]+") do
			if not is_ip(v) then return nil, "Custom DNS must be IPv4 addresses" end
		end
		f.ipv6         = "0"  -- IPv6 is removed from this firmware
		f.disable_dhcp = fv("disable_dhcp") and "1" or "0"
		return f
	end

	f.ipaddr  = clean_text(fv("ipaddr"), 15)
	f.netmask = clean_text(fv("netmask"), 15)
	f.gateway = clean_text(fv("gateway"), 15)
	if not is_ip(f.ipaddr) or not is_ip(f.netmask) then return nil, "Invalid IPv4 address or netmask" end
	if f.gateway ~= "" and not is_ip(f.gateway) then return nil, "Invalid gateway" end

	f.ch2 = fv("ch2") or "5"
	if not (tonumber(f.ch2) and tonumber(f.ch2) >= 1 and tonumber(f.ch2) <= 13) then return nil, "Invalid 2.4 GHz channel" end
	f.ch5 = fv("ch5") or "116"
	local c5 = tonumber(f.ch5)
	if not (c5 and c5 >= 36 and c5 <= 165) then return nil, "Invalid 5 GHz channel" end

	f.guests = fv("guests") or "0"
	if not in_list(f.guests, {"0", "1", "2", "3"}) then return nil, "Invalid guest SSID count" end

	f.vlan = clean_text(fv("vlan"), 4)
	if f.vlan ~= "" then
		local n = tonumber(f.vlan)
		if not f.vlan:match("^%d+$") or n < 2 or n > 4094 then return nil, "VLAN ID must be 2-4094" end
	end

	if f.mode == "wds" then
		f.wds_type = fv("wds_type") == "receiver" and "receiver" or "sender"
		f.wds_id   = clean_text(fv("wds_id"), 32)
		f.wds_enc  = fv("wds_enc") or "hide"
		if not in_list(f.wds_enc, {"hide", "none", "psk2", "sae"}) then return nil, "Invalid WDS encryption" end
		f.wds_key  = clean_text(fv("wds_key"), 63)
		if (f.wds_enc == "psk2" or f.wds_enc == "sae") and #f.wds_key < 8 then return nil, "WDS key must be at least 8 characters" end
	elseif f.mode == "mesh" then
		f.mesh_id  = clean_text(fv("mesh_id"), 32)
		f.mesh_enc = fv("mesh_enc") == "sae" and "sae" or "none"
		f.mesh_key = clean_text(fv("mesh_key"), 63)
		if f.mesh_enc == "sae" and #f.mesh_key < 8 then return nil, "Mesh key must be at least 8 characters" end
	end
	return f
end

local function store(f)
	local uci = ucimod.cursor()
	local keys = { "mode","wan_if","pppoe_user","pppoe_pass","dns","ipv6","disable_dhcp",
		"ipaddr","netmask","gateway","ssid","ch2","ch5","guests","vlan","wpass",
		"wds_type","wds_id","wds_enc","wds_key","mesh_id","mesh_enc","mesh_key" }
	for _, k in ipairs(keys) do
		if f[k] ~= nil and f[k] ~= "" then
			uci:set("wrtmax", "quick", k, f[k])
		else
			uci:delete("wrtmax", "quick", k)
		end
	end
	uci:save("wrtmax")
	uci:commit("wrtmax")
end

local function back(msg, ok)
	http.redirect(disp.build_url("admin/wrtmax/quicksetup") ..
		"?" .. (ok and "ok=" or "err=") .. http.urlencode(msg))
end

function action_apply()
	if http.getenv("REQUEST_METHOD") ~= "POST" then return back("POST required") end
	local f, err = validate()
	if not f then return back(err) end
	store(f)
	if fv("do") == "save" then return back("Settings saved (not applied)", true) end
	-- detached run; the script itself restarts services after 3 s
	sys.call("/usr/libexec/wrtmax/apply.sh >/tmp/wrtmax-apply.log 2>&1 &")
	back("Applying - the network will restart in a few seconds", true)
end

function action_toggle_reset()
	local uci = ucimod.cursor()
	if http.getenv("REQUEST_METHOD") ~= "POST" then
		http.status(405, "Method Not Allowed"); return
	end
	local cur = uci:get("wrtmax", "main", "reset_lock") or "0"
	local new = (cur == "1") and "0" or "1"
	uci:set("wrtmax", "main", "reset_lock", new)
	uci:save("wrtmax"); uci:commit("wrtmax")
	http.prepare_content("application/json")
	http.write_json({ reset_lock = new == "1" })
end

function action_metrics()
	http.prepare_content("application/json")
	local raw = fs.readfile("/tmp/wrtmax-metrics.json")
	http.write(raw and #raw > 0 and raw or '{"error":"wrtmax-guard is not running"}')
end
