# Which page is up: title, hub, summary or reaper, or none of them during a run. Also the way back:
# Esc, and the browser's or phone's back button, which must never close the game mid-run.
class_name Flow
extends Control

signal run_started(worn: Array)
signal page_changed(page: String) # "" during a run
signal back_in_run

const FADE := 0.2

var page := ""
var _pages: Dictionary[String, Screen] = {}
var _js: JavaScriptObject # kept so the callback isn't freed


func setup(layout: Layout) -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	_pages = {"title": TitleScreen.new(), "hub": HubScreen.new(), "summary": SummaryScreen.new(), "reaper": ReaperScreen.new()}
	for screen: Screen in _pages.values():
		screen.layout = layout
		screen.hide()
		screen.go.connect(open)
		layout.layout_changed.connect(screen.place)
		add_child(screen)
	hide()
	if OS.has_feature("web"):
		_js = JavaScriptBridge.create_callback(func(_args: Array) -> void: back())
		JavaScriptBridge.get_interface("window").addEventListener("popstate", _js)
		_guard()


# One step of history to go back through, so back reaches the game before it leaves the page.
func _guard() -> void:
	JavaScriptBridge.eval("history.pushState({cairnhex:1},'')")


func open(to: String, params := {}) -> void:
	var from: Screen = _pages.get(page)
	page = "" if to == "run" else to
	if from and from != _pages.get(page):
		from.hide()
	page_changed.emit(page)
	visible = page != ""
	if to == "run":
		run_started.emit(params.get("worn", []))
		return
	var screen := _pages[page]
	screen.show()
	screen.place()
	screen.open(params)
	if screen != from:
		screen.modulate.a = 0.0
		create_tween().tween_property(screen, "modulate:a", 1.0, FADE)


func back() -> void:
	if page == "":
		_guard_web()
		back_in_run.emit()
		return
	var to := _pages[page].back()
	if to == "":
		if OS.has_feature("web"):
			JavaScriptBridge.eval("history.back()") # nothing left to lose: let them go
		return
	_guard_web()
	if to != page:
		open(to)


func _guard_web() -> void:
	if OS.has_feature("web"):
		_guard()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		back()
