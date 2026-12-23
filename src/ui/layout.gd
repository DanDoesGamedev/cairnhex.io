# Picks portrait or landscape and hands out the board zone. One logical pixel is one CSS pixel
# (scaled up on big screens), so text and touch targets keep their real size on every phone.
class_name Layout
extends Node

signal layout_changed

enum Mode { PORTRAIT, LANDSCAPE }

var mode := Mode.PORTRAIT
var compact := false # landscape phone: too short for the placeholder panels
var size := Vector2(390, 844)
var inset_top := 0.0 # notch
var inset_bottom := 0.0 # home indicator
var inset_left := 0.0
var inset_right := 0.0
var pad_visible := false: # the direction pad needs a taller action bar
	set(v):
		pad_visible = v
		layout_changed.emit()


func _ready() -> void:
	pad_visible = not DisplayServer.is_touchscreen_available()
	get_window().size_changed.connect(refresh)


func refresh() -> void:
	var window := get_window()
	var css := Vector2(window.size) / maxf(DisplayServer.screen_get_scale(), 1.0)
	mode = Mode.PORTRAIT if css.x / css.y < Data.tunables.layout.portrait_max_aspect else Mode.LANDSCAPE
	var target := Vector2(390, 844) if mode == Mode.PORTRAIT else Vector2(1200, 720)
	var zoom := clampf(minf(css.x / target.x, css.y / target.y), 1.0, 2.0)
	size = css / zoom
	compact = mode == Mode.LANDSCAPE and size.y < Data.tunables.layout.compact_height
	var want := Vector2i(size.round())
	if window.content_scale_size != want:
		window.content_scale_size = want
	_read_insets(zoom)
	layout_changed.emit()


func side_width() -> float:
	return Data.tunables.layout["side_panel_compact" if compact else "side_panel"]


func action_height() -> float:
	return Data.tunables.layout["action_bar_pad" if pad_visible else "action_bar"] + inset_bottom


# Room for the info panel under the board, so opening it never moves the board.
func docks_info() -> bool:
	return mode == Mode.LANDSCAPE and not compact


# Where the info panel may go: the dock, or over the bottom of the board on phones.
func info_area() -> Rect2:
	var l: Dictionary = Data.tunables.layout
	if mode == Mode.PORTRAIT:
		return Rect2(l.margin, l.top_bar + inset_top, size.x - l.margin * 2, size.y - l.top_bar - inset_top - l.event_strip - action_height() - l.margin)
	var x: float = side_width() + inset_left + l.margin
	var h: float = l.info_panel if docks_info() else size.y - l.margin * 2
	return Rect2(x, size.y - h - l.margin, size.x - x - side_width() - inset_right - l.margin, h)


func board_zone() -> Rect2:
	var l: Dictionary = Data.tunables.layout
	var zone := Rect2(Vector2.ZERO, size)
	if mode == Mode.PORTRAIT:
		zone = zone.grow_individual(0, -(l.top_bar + inset_top), 0, -(l.event_strip + action_height()))
	else:
		zone = zone.grow_individual(-(side_width() + inset_left), 0, -(side_width() + inset_right), -(l.info_panel + l.margin if docks_info() else 0.0))
	return zone.grow(-l.margin)


# The page exposes the CSS safe areas as --sat, --sar, --sab and --sal (see export_presets.cfg).
func _read_insets(zoom: float) -> void:
	if not OS.has_feature("web"):
		return
	var js := "['t','r','b','l'].map(s=>parseFloat(getComputedStyle(document.documentElement).getPropertyValue('--sa'+s))||0).join()"
	var v := str(JavaScriptBridge.eval(js)).split_floats(",")
	inset_top = v[0] / zoom
	inset_right = v[1] / zoom
	inset_bottom = v[2] / zoom
	inset_left = v[3] / zoom
