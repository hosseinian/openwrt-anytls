#!/bin/sh

set -eu

RUNTIME_PACKAGES="sing-box ca-bundle ca-certificates kmod-tun"

has_command() {
	command -v "$1" >/dev/null 2>&1
}

is_installed_opkg() {
	opkg status "$1" 2>/dev/null | grep -q '^Status: .* installed'
}

is_installed_apk() {
	apk info -e "$1" >/dev/null 2>&1
}

missing_packages() {
	local pkg

	for pkg in $RUNTIME_PACKAGES; do
		if has_command opkg; then
			is_installed_opkg "$pkg" || echo "$pkg"
		elif has_command apk; then
			is_installed_apk "$pkg" || echo "$pkg"
		else
			echo "$pkg"
		fi
	done
}

install_with_opkg() {
	local pkgs

	pkgs="$(missing_packages | tr '\n' ' ')"
	[ -n "$pkgs" ] || return 0

	opkg update >/dev/null 2>&1 || true
	opkg install $pkgs >/dev/null 2>&1
}

install_with_apk() {
	local pkgs

	pkgs="$(missing_packages | tr '\n' ' ')"
	[ -n "$pkgs" ] || return 0

	apk update >/dev/null 2>&1 || true
	apk add $pkgs >/dev/null 2>&1
}

fetch_and_run() {
	local url="$1"
	local tmp="/tmp/sing-box-install.sh"

	rm -f "$tmp"

	if command -v curl >/dev/null 2>&1; then
		curl -fsSL "$url" -o "$tmp"
	elif command -v wget >/dev/null 2>&1; then
		wget --no-check-certificate -O "$tmp" "$url"
	elif command -v uclient-fetch >/dev/null 2>&1; then
		uclient-fetch --no-check-certificate -O "$tmp" "$url"
	else
		return 1
	fi

	sh "$tmp"
}

if has_command opkg; then
	install_with_opkg || true
fi

if has_command apk; then
	install_with_apk || true
fi

if ! has_command sing-box; then
	fetch_and_run "https://sing-box.app/install.sh"
fi

if has_command opkg; then
	opkg install ca-bundle ca-certificates kmod-tun >/dev/null 2>&1 || true
elif has_command apk; then
	apk add ca-bundle ca-certificates kmod-tun >/dev/null 2>&1 || true
fi

[ -x /usr/bin/sing-box ] || exit 1

if [ ! -c /dev/net/tun ] && has_command modprobe; then
	modprobe tun >/dev/null 2>&1 || true
fi

[ -c /dev/net/tun ]
