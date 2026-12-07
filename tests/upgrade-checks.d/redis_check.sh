#!/bin/bash
# redis_check.sh: the Redis checks of the upgrade test (decision 0090), run
# inside the node: the ACL user admin logs in with the db secret (read from
# /etc/keel/secrets/db_password, never printed), a key is written, read
# back and removed, and a wrong password is refused. Each line:
# pass|fail, check, detail.
r() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }
c() { REDISCLI_AUTH="$(cat /etc/keel/secrets/db_password)" redis-cli --no-auth-warning -h ::1 -p 6379 --user admin "$@" 2>&1; }
[ "$(c PING)" = PONG ] && r pass login "admin on ::1" || r fail login "admin on ::1"
k="keel-upgrade-check:$$"; v="v$(date +%s)"
[ "$(c SET "$k" "$v")" = OK ] && [ "$(c GET "$k")" = "$v" ] && r pass write "set and get" || r fail write "set and get"
[ "$(c DEL "$k")" = 1 ] && r pass write-cleanup "deleted" || r fail write-cleanup "not deleted"
got=$(REDISCLI_AUTH=wrong-password-x redis-cli --no-auth-warning -h ::1 -p 6379 --user admin PING 2>&1)
[[ $got == *WRONGPASS* ]] && r pass wrong-password "refused" || r fail wrong-password "not refused"
