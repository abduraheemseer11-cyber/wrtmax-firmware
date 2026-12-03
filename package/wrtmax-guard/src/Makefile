CC ?= gcc
CFLAGS ?= -Os -Wall -Wextra
all: wrtmax-guard
wrtmax-guard: wrtmax-guard.c
	$(CC) $(CFLAGS) $(LDFLAGS) -o $@ $<
clean:
	rm -f wrtmax-guard
