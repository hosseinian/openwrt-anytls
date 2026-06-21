#!/usr/bin/lua

local jsonc = require "luci.jsonc"
local anytls = require "luci.model.anytls"

local output_path = arg[1]
local settings, parsed, err = anytls.load_config()

if not settings then
	io.stderr:write((err or "unknown error") .. "\n")
	os.exit(1)
end

local route_mode = settings.route_mode or "global"
local iface = settings.interface_name or "sbanytls"
local insecure = settings.allow_insecure == "1" or parsed.insecure
local iran_direct = settings.iran_direct == "1"

local outbound = {
	type = "anytls",
	tag = "proxy",
	server = parsed.host,
	server_port = tonumber(parsed.port),
	password = parsed.password,
	tls = {
		enabled = parsed.tls_enabled,
		server_name = parsed.sni or parsed.host,
		insecure = insecure
	}
}

if parsed.alpn and #parsed.alpn > 0 then
	outbound.tls.alpn = parsed.alpn
end

local rules = {
	{
		action = "sniff"
	},
	{
		protocol = "dns",
		action = "hijack-dns"
	},
	{
		ip_is_private = true,
		action = "route",
		outbound = "direct"
	}
}

if parsed.host_type == "ipv4" then
	table.insert(rules, 1, {
		ip_cidr = { parsed.host .. "/32" },
		action = "route",
		outbound = "direct"
	})
elseif parsed.host_type == "domain" then
	table.insert(rules, 1, {
		domain = { parsed.host },
		action = "route",
		outbound = "direct"
	})
end

if parsed.sni and parsed.sni ~= "" and parsed.sni ~= parsed.host then
	table.insert(rules, 1, {
		domain = { parsed.sni },
		action = "route",
		outbound = "direct"
	})
end

local config = {
	log = {
		level = "info",
		timestamp = true
	},
	dns = {
		strategy = "ipv4_only",
		independent_cache = true,
		cache_capacity = 1024,
		final = "dns-doh-1",
		servers = {
			{
				tag = "dns-local",
				type = "local"
			},
			{
				tag = "dns-udp-1",
				type = "udp",
				server = "1.1.1.1",
				server_port = 53
			},
			{
				tag = "dns-udp-8",
				type = "udp",
				server = "8.8.8.8",
				server_port = 53
			},
			{
				tag = "dns-doh-1",
				type = "https",
				server = "1.1.1.1",
				server_port = 443,
				path = "/dns-query",
				detour = "proxy"
			},
			{
				tag = "dns-doh-google",
				type = "https",
				server = "dns.google",
				server_port = 443,
				path = "/dns-query",
				detour = "proxy"
			}
		},
		rules = {
			{
				domain = {
					"panel.gajetly.ir",
					"dns.google",
					"one.one.one.one",
					"cloudflare-dns.com"
				},
				server = "dns-udp-1"
			},
			{
				query_type = { "A", "AAAA" },
				server = "dns-doh-1"
			}
		}
	},
	inbounds = {
		{
			type = "tun",
			tag = "tun-in",
			interface_name = iface,
			address = { "172.19.0.1/30" },
			mtu = 1400,
			stack = "system",
			auto_route = true,
			auto_redirect = route_mode == "global",
			strict_route = false
		}
	},
	outbounds = {
		outbound,
		{
			type = "direct",
			tag = "direct"
		},
		{
			type = "block",
			tag = "block"
		}
	},
	route = {
		auto_detect_interface = true,
		default_domain_resolver = "dns-udp-1",
		final = "proxy",
		rules = rules
	},
	experimental = {
		cache_file = {
			enabled = true
		}
	}
}

if iran_direct then
	table.insert(config.dns.rules, {
		rule_set = { "geosite-ir" },
		server = "dns-udp-1"
	})

	config.route.rule_set = {
		{
			tag = "geosite-ir",
			type = "remote",
			format = "binary",
			url = "https://raw.githubusercontent.com/Chocolate4U/Iran-sing-box-rules/rule-set/geosite-ir.srs",
			update_interval = "24h",
			download_detour = "proxy"
		},
		{
			tag = "geoip-ir",
			type = "remote",
			format = "binary",
			url = "https://raw.githubusercontent.com/Chocolate4U/Iran-sing-box-rules/rule-set/geoip-ir.srs",
			update_interval = "24h",
			download_detour = "proxy"
		}
	}

	table.insert(config.route.rules, #config.route.rules, {
		rule_set = { "geosite-ir" },
		action = "route",
		outbound = "direct"
	})

	table.insert(config.route.rules, #config.route.rules, {
		rule_set = { "geoip-ir" },
		action = "route",
		outbound = "direct"
	})
end

local blob = jsonc.stringify(config, true)

if not blob then
	io.stderr:write("failed to encode json\n")
	os.exit(1)
end

if output_path and output_path ~= "" then
	local fp, open_err = io.open(output_path, "w")
	if not fp then
		io.stderr:write((open_err or "failed to open output file") .. "\n")
		os.exit(1)
	end
	fp:write(blob)
	fp:write("\n")
	fp:close()
else
	io.write(blob)
	io.write("\n")
end
