#!/bin/sh
# Re-assert STP / isolation after network restarts (idempotent).
W=/etc_ro/wrtmax
[ -x $W/port-guard.sh ] && $W/port-guard.sh apply
exit 0
