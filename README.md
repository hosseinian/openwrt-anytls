# luci-app-anytls

LuCI management app for running an AnyTLS client on OpenWrt with transparent routing through `sing-box`.

[Persian documentation](README.fa.md)

## Features

- import an `anytls://...` share link
- generate a router-safe `sing-box` configuration automatically
- connect, disconnect, and show live service status
- show uptime, RX, TX, and total traffic counters
- run a Google ping test from the router
- enable autostart on reboot
- support `Global redirect` and `PBR compatible` routing modes
- expose the TUN device as `network.anytls` for `pbr`
- optionally route Iranian domains and IP ranges directly
- optionally allow insecure TLS for broken server certificate chains

## Runtime Dependencies

The package is intentionally shipped with standard OpenWrt package dependencies so `opkg` can resolve them during installation, similar to other LuCI apps.

Direct package dependencies:

- `luci-base`
- `luci-lua-runtime`
- `luci-compat`
- `sing-box`

Notes:

- `sing-box` itself pulls extra low-level dependencies such as `ca-bundle`, `kmod-tun`, `kmod-inet-diag`, and libraries from the configured OpenWrt feeds.
- `ca-certificates` is treated as an optional helper package by the runtime installer, not a hard package dependency.
- If a dependency is still missing at runtime, the helper script `/usr/libexec/anytls/install_singbox.sh` tries to install the missing packages automatically using `opkg` or `apk`.

## Installation

### On a router

1. Make sure your OpenWrt package feeds are configured and reachable.
2. Upload the generated IPK to the router.
3. Install it with:

```sh
opkg install /tmp/luci-app-anytls_*.ipk
```

If feeds are healthy, OpenWrt should install the missing dependencies automatically.

After installation:

1. Open LuCI.
2. Go to `Services -> AnyTLS`.
3. Paste your AnyTLS share link.
4. Save and Apply.
5. Click `Connect`.

### In OpenWrt buildroot

Copy this package directory into your OpenWrt source tree:

```sh
cp -r luci-app-anytls package/
make menuconfig
```

Select:

```text
LuCI  --->
  3. Applications  --->
    <*> luci-app-anytls
```

## How It Works

- The LuCI form stores settings in `/etc/config/anytls`.
- The init script `/etc/init.d/anytls` renders `/var/etc/anytls-sing-box.json`.
- `sing-box` is started with a TUN inbound and transparent routing rules.
- In `Global redirect` mode, all router traffic is sent through AnyTLS except explicit direct rules.
- In `PBR compatible` mode, the TUN device remains available for policy rules through `network.anytls`.
- The `Connect` button performs a clean stop/start cycle so updated settings and share links apply immediately.

## Iran Direct Routing

When `Direct Iran traffic` is enabled, the generated config downloads public Iran rule-set files from `Chocolate4U/Iran-sing-box-rules` and routes matching Iranian domains and IP ranges directly.

Current rule-set sources:

- `https://raw.githubusercontent.com/Chocolate4U/Iran-sing-box-rules/rule-set/geosite-ir.srs`
- `https://raw.githubusercontent.com/Chocolate4U/Iran-sing-box-rules/rule-set/geoip-ir.srs`

## Troubleshooting

### The LuCI page is missing or errors with Lua/CBI messages

This usually means the router is missing `luci-lua-runtime` or `luci-compat`, or package feeds failed during install.

Try:

```sh
opkg update
opkg install luci-lua-runtime luci-compat
```

### The service starts and immediately stops

Check:

```sh
/etc/init.d/anytls status
logread -e anytls -e sing-box | tail -n 100
```

### TLS verification fails

If your server certificate chain is invalid or incomplete, enable the `Allow insecure TLS` option in LuCI or append `&insecure=1` to the share link.

### Iranian websites are not going direct

Apply the settings and restart the service:

```sh
/etc/init.d/anytls stop
FORCE=1 /etc/init.d/anytls start
```

Then inspect the generated config:

```sh
grep -n 'geosite-ir\|geoip-ir' /var/etc/anytls-sing-box.json
```

## Public Repository Notes

- This repository is safe to publish publicly.
- Do not publish real share links, passwords, generated runtime configs, or screenshots containing live credentials.
- Keep all examples sanitized.

## License

MIT
