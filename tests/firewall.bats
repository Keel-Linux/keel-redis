#!/usr/bin/env bats
# The ports that the Webmin firewall of the recipe opens on the uplink
# (WEBMIN_FW_TCP_INCOMING of the Makefile; common's conf/turnkey.d/
# webmin-fw opens each of them). keel makes its nftables table from the
# manifests and opens a port of "expose: mesh" only on the WireGuard
# interface (keel/manifest/firewall.py, decision 0041, item 6). 6379 is a
# mesh port in the manifest, so it is not in this list. Keel Core has no
# web shell on 12320 (TurnKey removed shellinabox in 18.0), so 12320 is
# not in it either. The services screen of confconsole names only what the
# image has, and names Webmin by the access network, not by an address. The same tests are in keel-mariadb (#40).

bats_require_minimum_version 1.5.0

MAKEFILE="$BATS_TEST_DIRNAME/../Makefile"
SERVICES="$BATS_TEST_DIRNAME/../overlay/etc/confconsole/services.txt"

# the ports of the one WEBMIN_FW_TCP_INCOMING line, one a line
incoming() {
    [ "$(grep -c '^WEBMIN_FW_TCP_INCOMING *=' "$MAKEFILE")" -eq 1 ]
    sed -n 's/^WEBMIN_FW_TCP_INCOMING *= *//p' "$MAKEFILE" | tr -s ' ' '\n'
}

@test "firewall: the uplink list opens SSH and Webmin, and nothing else" {
    run incoming
    [ "$status" -eq 0 ]
    [ "$(sort -n <<< "$output" | tr '\n' ' ')" = "22 12321 " ]
}

@test "firewall: the uplink list does not open 6379, a mesh port" {
    run incoming
    [ "$status" -eq 0 ]
    run ! grep -qx 6379 <<< "$output"
}

@test "firewall: the uplink list does not open 12320, no web shell is there" {
    run incoming
    [ "$status" -eq 0 ]
    run ! grep -qx 12320 <<< "$output"
}

@test "services: no web shell, which the image does not have" {
    run ! grep -qi 'web shell' "$SERVICES"
    run ! grep -q ':12320' "$SERVICES"
}

@test "services: SSH and Redis for both address families, the access network once" {
    [ "$(grep -c '^SSH/SFTP: ' "$SERVICES")" -eq 2 ]
    [ "$(grep -c '^Redis: ' "$SERVICES")" -eq 2 ]
    [ "$(grep -c '^Admin: ' "$SERVICES")" -eq 1 ]
}

# Webmin answers only on the access network of the administrators (decision
# 0098, keel-core 0.1.5): the screen names the access network and the
# confconsole screen that adds a computer to it, as Core's does, and no
# outside address of Webmin
@test "services: no outside address of Webmin, the Admin access screen instead" {
    run ! grep -q ':12321' "$SERVICES"
    run ! grep -q '^Webmin:' "$SERVICES"
    grep -qx 'Admin:      the access network: confconsole, Instance, Admin access' "$SERVICES"
}
