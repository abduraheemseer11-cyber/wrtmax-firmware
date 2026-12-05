#!/bin/sh
# Physical reset button handler (userspace). K2 reset button GPIO: set RESET_GPIO (VERIFY on your board).
# Honors: nvram wrtmax_reset_lock (1 = ignore all presses).
RESET_GPIO=13
pressed(){ [ "$(gpio r $RESET_GPIO 2>/dev/null | tr -dc 0-9)" = "0" ]; }
while :; do
  sleep 1
  pressed || continue
  T=0; while pressed; do sleep 1; T=$((T+1)); [ $T -ge 10 ] && break; done
  [ "$(nvram get wrtmax_reset_lock)" = "1" ] && { logger -t reset "press ignored (locked)"; continue; }
  if [ $T -ge 10 ]; then
    logger -t reset "factory reset"; /sbin/mtd_storage.sh fill 2>/dev/null; nvram set restore_defaults=1; nvram commit; reboot
  else
    logger -t reset "restart Wi-Fi"; for i in ra0 rai0; do ifconfig $i down; ifconfig $i up; done
  fi
done
