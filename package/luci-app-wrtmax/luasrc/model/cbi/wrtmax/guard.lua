-- Services > WrtMax Guard : daemon thresholds (CBI model)
local sys = require("luci.sys")

m = Map("wrtmax", translate("WrtMax Guard"),
	translate("Port error protection, idle eco-mode, silent spectrum scan and auto-upgrade."))

s = m:section(NamedSection, "guard", "guard", translate("Guard daemon"))
s.addremove = false

o = s:option(Flag, "enabled", translate("Enable daemon")); o.rmempty = false
o = s:option(Value, "poll_interval", translate("Port poll interval (s)")); o.datatype = "range(2,3600)"; o.default = "10"
o = s:option(Value, "err_threshold", translate("Errors per poll that count as a flood")); o.datatype = "uinteger"; o.default = "200"
o = s:option(Value, "err_consecutive", translate("Consecutive floods before port shutdown")); o.datatype = "range(1,100)"; o.default = "3"
o = s:option(Value, "recover_minutes", translate("Re-enable port after (minutes, 0 = never)")); o.datatype = "uinteger"; o.default = "0"

o = s:option(Flag, "eco_enabled", translate("Idle eco-mode and spectrum scan")); o.rmempty = false
o = s:option(Value, "eco_after_minutes", translate("Eco-mode after N minutes with 0 clients")); o.datatype = "uinteger"; o.default = "240"
o = s:option(Value, "scan_after_minutes", translate("Spectrum scan + update check after N minutes")); o.datatype = "uinteger"; o.default = "360"
o = s:option(Value, "eco_reduce_db", translate("Eco TX power reduction (dB; 3 dB = 50 %)")); o.datatype = "range(1,20)"; o.default = "3"

u = m:section(NamedSection, "update", "update", translate("Auto-upgrade"))
o = u:option(Flag, "enabled", translate("Enable auto-upgrade")); o.rmempty = false
o = u:option(Value, "url", translate("latest.json URL")); o.datatype = "string"
o.description = translate('JSON: {"version":"..","file":"fw.bin","sha256":".."}; the image must be in the same folder.')

function m.on_after_commit(self)
	sys.call("/etc/init.d/wrtmax-guard restart >/dev/null 2>&1 &")
end

return m
