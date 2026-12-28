class_name SceneHud
extends Control
## Popisky nad 3D scénou minihry: titulek, čas, jmenovky, skóre a výsledek.

var _title: Label
var _note: Label
var _clock: Label
var _verdict: Label
var _corners: Array[Label] = []
var _scores: Array[Label] = []


func _init() -> void:
	Ui.fill(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title = _boxed(40, PRESET_CENTER_TOP, 16)
	_clock = _boxed(34, PRESET_CENTER_TOP, 96)
	_note = _boxed(30, PRESET_CENTER_BOTTOM, -18)
	_verdict = _boxed(90, PRESET_CENTER, 0)
	for p in 2:
		var side := PRESET_TOP_LEFT if p == 0 else PRESET_TOP_RIGHT
		for spec: Array in [[_corners, 28, 16], [_scores, 48, 116]]:
			var l := _boxed(spec[1], side, spec[2])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if p == 0 else HORIZONTAL_ALIGNMENT_RIGHT
			l.add_theme_color_override("font_color", Ui.PLAYER[p])
			spec[0].append(l)


func title(text: String, color := Ui.GOLD) -> void:
	_show_text(_title, text, color)


func note(text: String, color := Ui.CREAM) -> void:
	_show_text(_note, text, color)


func corner(player: int, player_name: String, text: String) -> void:
	_show_text(_corners[player], "%s\n%s" % [player_name, text], Ui.PLAYER[player])


## Zbývající čas. Záporný ukazatel schová.
func clock(left: float, _total: float) -> void:
	_show_text(_clock, "" if left < 0.0 else str(ceili(left)), Ui.ROSE if left <= 5.0 else Ui.CREAM)


## Body hráče. need = 0 ukáže jen číslo, záporné body ukazatel schovají.
func score(player: int, points: int, need: int) -> void:
	var text := "" if points < 0 else (str(points) if need == 0 else "%d/%d" % [points, need])
	_show_text(_scores[player], text, Ui.PLAYER[player])


## Velký nápis přes střed, třeba výsledek.
func verdict(text: String, color: Color) -> void:
	_show_text(_verdict, text, color)


func _show_text(l: Label, text: String, color: Color) -> void:
	l.text = text
	l.add_theme_color_override("font_color", color)
	l.get_parent_control().visible = text != ""


func _boxed(size: int, preset: LayoutPreset, offset: float) -> Label:
	var l := Ui.label("", size)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	var box := Ui.panel(l, Color(Ui.NIGHT, 0.86), 14)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(preset)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	if preset == PRESET_TOP_LEFT or preset == PRESET_TOP_RIGHT:
		var side := 18.0 if preset == PRESET_TOP_LEFT else -18.0
		box.grow_horizontal = Control.GROW_DIRECTION_END if side > 0.0 else Control.GROW_DIRECTION_BEGIN
		box.offset_left = side
		box.offset_right = side
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN if preset == PRESET_CENTER_BOTTOM \
			else (Control.GROW_DIRECTION_BOTH if preset == PRESET_CENTER else Control.GROW_DIRECTION_END)
	box.offset_top = offset
	box.offset_bottom = offset
	box.visible = false
	add_child(box)
	return l
