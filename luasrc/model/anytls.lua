local uci = require "luci.model.uci".cursor()
local fs = require "nixio.fs"
local sys = require "luci.sys"
local util = require "luci.util"

local M = {}

local function trim(value)
	return (value or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function read_num(path)
	local value = trim(fs.readfile(path) or "")
	return tonumber(value) or 0
end

local function url_decode(value)
	if not value then
		return nil
	end

	value = value:gsub("+", " ")
	value = value:gsub("%%(%x%x)", function(hex)
		return string.char(tonumber(hex, 16))
	end)

	return value
end

local function parse_query(query)
	local out = {}

	for pair in (query or ""):gmatch("[^&]+") do
		local key, value = pair:match("^([^=]+)=?(.*)$")
		if key then
			out[url_decode(key)] = url_decode(value)
		end
	end

	return out
end

local function split_csv(value)
	local out = {}

	for item in (value or ""):gmatch("[^,]+") do
		item = trim(item)
		if item ~= "" then
			out[#out + 1] = item
		end
	end

	return out
end

local function detect_host_type(host)
	if (host or ""):match("^%d+%.%d+%.%d+%.%d+$") then
		return "ipv4"
	end

	if (host or ""):match("^[%w%-%.]+$") then
		return "domain"
	end

	return "unknown"
end

function M.parse_share_link(link)
	link = trim(link)

	if link == "" then
		return nil, "AnyTLS share link is empty"
	end

	if not link:match("^anytls://") then
		return nil, "Share link must start with anytls://"
	end

	local rest = link:sub(10)
	local fragment
	local query = ""

	local hash_pos = rest:find("#", 1, true)
	if hash_pos then
		fragment = url_decode(rest:sub(hash_pos + 1))
		rest = rest:sub(1, hash_pos - 1)
	end

	local query_pos = rest:find("?", 1, true)
	if query_pos then
		query = rest:sub(query_pos + 1)
		rest = rest:sub(1, query_pos - 1)
	end

	local password_enc, authority = rest:match("^(.-)@(.+)$")
	if not password_enc or not authority then
		return nil, "Share link is missing password or host"
	end

	local host, port = authority:match("^%[([^%]]+)%]:(%d+)$")
	if not host then
		host, port = authority:match("^([^:]+):(%d+)$")
	end

	if not host or not port then
		return nil, "Share link host or port is invalid"
	end

	local params = parse_query(query)
	local security = (params.security or "tls"):lower()
	local insecure = params.insecure == "1" or params.allowinsecure == "1" or params.allowInsecure == "1"

	return {
		raw = link,
		password = url_decode(password_enc),
		host = host,
		port = tonumber(port),
		host_type = detect_host_type(host),
		remark = fragment or "",
		security = security,
		tls_enabled = security == "tls",
		sni = params.sni or params.serverName or host,
		insecure = insecure,
		alpn = split_csv(params.alpn)
	}
end

function M.load_config()
	local settings = {
		enabled = uci:get("anytls", "settings", "enabled") or "0",
		share_link = trim(uci:get("anytls", "settings", "share_link") or ""),
		route_mode = uci:get("anytls", "settings", "route_mode") or "global",
		interface_name = uci:get("anytls", "settings", "interface_name") or "sbanytls",
		ping_target = uci:get("anytls", "settings", "ping_target") or "8.8.8.8",
		iran_direct = uci:get("anytls", "settings", "iran_direct") or "1",
		allow_insecure = uci:get("anytls", "settings", "allow_insecure") or "0"
	}

	local parsed, err = M.parse_share_link(settings.share_link)
	if not parsed then
		return nil, nil, err
	end

	return settings, parsed
end

local function read_uptime()
	local since = read_num("/var/run/anytls/connected_since")
	if since <= 0 then
		return 0
	end

	local now = os.time()
	if now < since then
		return 0
	end

	return now - since
end

local function format_bytes(value)
	local units = { "B", "KB", "MB", "GB", "TB" }
	local idx = 1
	local num = tonumber(value) or 0

	while num >= 1024 and idx < #units do
		num = num / 1024
		idx = idx + 1
	end

	if idx == 1 then
		return ("%d %s"):format(num, units[idx])
	end

	return ("%.2f %s"):format(num, units[idx])
end

function M.get_status()
	local settings, parsed, err = M.load_config()
	local iface = settings and settings.interface_name or (uci:get("anytls", "settings", "interface_name") or "sbanytls")
	local rx = read_num("/sys/class/net/" .. iface .. "/statistics/rx_bytes")
	local tx = read_num("/sys/class/net/" .. iface .. "/statistics/tx_bytes")
	local uptime = read_uptime()
	local running = sys.call("/etc/init.d/anytls status >/dev/null 2>&1") == 0
	local operstate = trim(fs.readfile("/sys/class/net/" .. iface .. "/operstate") or "down")

	return {
		running = running,
		enabled = (uci:get("anytls", "settings", "enabled") or "0") == "1",
		share_link_valid = settings ~= nil,
		error = settings and nil or err,
		interface_name = iface,
		interface_up = operstate == "up",
		route_mode = settings and settings.route_mode or (uci:get("anytls", "settings", "route_mode") or "global"),
		iran_direct = settings and settings.iran_direct == "1" or (uci:get("anytls", "settings", "iran_direct") or "1") == "1",
		allow_insecure = settings and settings.allow_insecure == "1" or (uci:get("anytls", "settings", "allow_insecure") or "0") == "1",
		pbr_installed = fs.access("/etc/init.d/pbr") or false,
		singbox_installed = sys.call("command -v sing-box >/dev/null 2>&1") == 0,
		server = settings and parsed.host or "",
		port = settings and parsed.port or "",
		sni = settings and (parsed.sni or "") or "",
		remark = settings and (parsed.remark or "") or "",
		uptime_seconds = uptime,
		uptime_human = ("%02d:%02d:%02d"):format(math.floor(uptime / 3600), math.floor((uptime % 3600) / 60), uptime % 60),
		rx_bytes = rx,
		tx_bytes = tx,
		total_bytes = rx + tx,
		rx_human = format_bytes(rx),
		tx_human = format_bytes(tx),
		total_human = format_bytes(rx + tx)
	}
end

function M.ping_google()
	local iface = uci:get("anytls", "settings", "interface_name") or "sbanytls"
	local target = uci:get("anytls", "settings", "ping_target") or "8.8.8.8"
	local cmd = "(ping -I " .. util.shellquote(iface) .. " -c 1 -W 3 " .. util.shellquote(target) ..
		" || ping -c 1 -W 3 " .. util.shellquote(target) .. ") 2>/dev/null"
	local output = sys.exec(cmd)
	local latency = output:match("time=([%d%.]+)%s*ms")

	if latency then
		return {
			ok = true,
			target = target,
			latency_ms = tonumber(latency),
			raw = trim(output)
		}
	end

	return {
		ok = false,
		target = target,
		error = "Ping failed",
		raw = trim(output)
	}
end

return M
