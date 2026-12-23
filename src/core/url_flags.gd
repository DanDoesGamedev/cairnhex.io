# Flags from the page URL on web (?seed=42) or the command line elsewhere (-- --seed=42).
class_name UrlFlags
extends RefCounted


static func read(key: String) -> String:
	if OS.has_feature("web"):
		return str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('%s') || ''" % key))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.trim_prefix("--%s=" % key)
	return ""
