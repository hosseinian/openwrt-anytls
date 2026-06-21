#!/bin/sh

set -e

IFACE="$(uci -q get anytls.settings.interface_name)"
[ -n "$IFACE" ] || IFACE="sbanytls"

CURRENT_PROTO="$(uci -q get network.anytls.proto)"
CURRENT_DEVICE="$(uci -q get network.anytls.device)"

if [ "$CURRENT_PROTO" != "none" ] || [ "$CURRENT_DEVICE" != "$IFACE" ]; then
	uci -q batch <<-EOF >/dev/null
		set network.anytls=interface
		set network.anytls.proto='none'
		set network.anytls.device='$IFACE'
		commit network
	EOF

	/etc/init.d/network reload >/dev/null 2>&1 || true
fi
