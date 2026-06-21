module("luci.controller.anytls", package.seeall)

local http = require "luci.http"
local sys = require "luci.sys"
local util = require "luci.util"
local anytls = require "luci.model.anytls"

function index()
	local page

	page = entry({"admin", "services", "anytls"}, cbi("anytls"), _("AnyTLS"), 60)
	page.dependent = true

	page = entry({"admin", "services", "anytls", "status"}, call("action_status"))
	page.leaf = true

	page = entry({"admin", "services", "anytls", "connect"}, call("action_connect"))
	page.leaf = true

	page = entry({"admin", "services", "anytls", "disconnect"}, call("action_disconnect"))
	page.leaf = true

	page = entry({"admin", "services", "anytls", "ping"}, call("action_ping"))
	page.leaf = true
end

local function write_json(payload)
	http.prepare_content("application/json")
	http.write_json(payload)
end

function action_status()
	write_json(anytls.get_status())
end

function action_connect()
	if sys.call("command -v sing-box >/dev/null 2>&1") ~= 0 then
		sys.call("/usr/libexec/anytls/install_singbox.sh >/tmp/anytls-install.log 2>&1")
	end
	local ok = sys.call("/etc/init.d/anytls stop >/dev/null 2>&1; FORCE=1 /etc/init.d/anytls start >/dev/null 2>&1") == 0
	write_json({ ok = ok, running = anytls.get_status().running })
end

function action_disconnect()
	local ok = sys.call("/etc/init.d/anytls stop >/dev/null 2>&1") == 0
	write_json({ ok = ok, running = anytls.get_status().running })
end

function action_ping()
	local payload = anytls.ping_google()
	write_json(payload)
end
