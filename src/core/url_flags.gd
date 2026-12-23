# Flags from the page URL (?seed=42), else from the engine arguments (-- --seed=42).
class_name UrlFlags
extends RefCounted


static func prefers_reduced_motion() -> bool:
	return OS.has_feature("web") and bool(JavaScriptBridge.eval("matchMedia('(prefers-reduced-motion: reduce)').matches"))


static func read(key: String) -> String:
	if OS.has_feature("web"):
		var value: Variant = JavaScriptBridge.eval("new URLSearchParams(location.search).get('%s') || ''" % key)
		if value: # null where the page forbids eval
			return str(value)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.trim_prefix("--%s=" % key)
	return ""
