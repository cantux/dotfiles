#!/bin/sh
sleep "$1"
[ -f /tmp/rollback.armed ] || exit 0
logger -t rollback "timer expired; restoring /etc/config from /tmp/config.rollback"
cp -a /tmp/config.rollback/. /etc/config/
sync
reboot
