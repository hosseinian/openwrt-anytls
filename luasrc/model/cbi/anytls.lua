local sys = require "luci.sys"

m = Map("anytls", translate("AnyTLS"), translate("Paste your AnyTLS share link here. The app will generate a sing-box transparent proxy config for your OpenWrt router."))

function m.on_after_commit(self)
	sys.call("/etc/init.d/anytls reload >/dev/null 2>&1")
end

s = m:section(NamedSection, "settings", "main", translate("Connection"))
s.anonymous = true

enabled = s:option(Flag, "enabled", translate("Enable on boot"))
enabled.rmempty = false
enabled.default = enabled.disabled
enabled.description = translate("When enabled, the AnyTLS tunnel starts automatically after router reboot.")

share = s:option(Value, "share_link", translate("AnyTLS share link"))
share.rmempty = false
share.datatype = "string"
share.placeholder = "anytls://PASSWORD@HOST:443?security=tls&sni=example.com#my-anytls"
share.description = translate("Example: anytls://TjEIzvvucz@108.61.117.10:443?security=tls&sni=panel.gajetly.ir#anytls-32540")

insecure = s:option(Flag, "allow_insecure", translate("Allow insecure TLS"))
insecure.rmempty = false
insecure.default = insecure.disabled
insecure.description = translate("Disable certificate verification for servers with invalid or incomplete TLS chains. Only use this when your AnyTLS server certificate cannot be fixed.")

iran = s:option(Flag, "iran_direct", translate("Direct Iran traffic"))
iran.rmempty = false
iran.default = iran.enabled
iran.description = translate("Route Iranian domains and IP ranges directly using remote rule-sets, while other traffic uses AnyTLS.")

route = s:option(ListValue, "route_mode", translate("Routing mode"))
route:value("global", translate("Global redirect"))
route:value("pbr", translate("PBR compatible"))
route.default = "global"
route.rmempty = false
route.description = translate("Global redirect sends the whole router traffic through AnyTLS. PBR compatible mode keeps the tun interface available for policy-based-routing.")

iface = s:option(Value, "interface_name", translate("TUN interface name"))
iface.default = "sbanytls"
iface.rmempty = false
iface.datatype = "uciname"
iface.description = translate("This device name is exposed to pbr as network interface anytls.")

ping_target = s:option(Value, "ping_target", translate("Google ping target"))
ping_target.default = "8.8.8.8"
ping_target.rmempty = false
ping_target.datatype = "host"
ping_target.description = translate("Used by the Ping button on the status panel.")

panel = m:section(SimpleSection)
panel.template = "anytls/status"

return m
