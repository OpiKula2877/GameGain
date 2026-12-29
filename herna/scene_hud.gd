class_name SceneHud
extends Control
## Popisky nad 3D scénou minihry: titulek, čas, jmenovky, skóre a výsledek.
## Střed obrazovky patří scéně, velký nápis je nad ním.

## Do kolika bodů se skóre kreslí okny, výš už jen číslem.
const MOST_PIPS := 5
## Výška velkého nápisu na obrazovce. Je nad středem, aby nezakryl vítěze.
const VERDICT_AT := 0.27

var _title: Label
var _title_box: PanelContainer
var _clock: BurnTimer
var _note: Label
var _note_box: PanelContainer
var _verdict: Label
var _band: PanelContainer
var _plates: Array[PlayerPlate] = []
var _states: Array[Label] = []
var _pips: Array[Pips] = []
var _numbers: Array[Label] = []


func _init() -> void:
	Ui.fill(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_title()
	_note = Ui.label("", 26)
	_note_box = PanelContainer.new()
	var strip := Ui.box(Color(Ui.INK, 0.82), 10, 12)
	strip.content_margin_left = 24
	strip.content_margin_right = 24
	_note_box.add_theme_stylebox_override("panel", strip)
	_note_box.add_child(_note)
	_place(_note_box, PRESET_CENTER_BOTTOM, -20)
	_note_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	for p in 2:
		_build_plate(p)
	_band = PanelContainer.new()
	var band := Ui.box(Color(Ui.INK, 0.78), 0, 22)
	band.border_width_top = 5
	band.border_width_bottom = 5
	_band.add_theme_stylebox_override("panel", band)
	_verdict = Ui.heading("", 84)
	_band.add_child(_verdict)
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE)
	_band.anchor_top = VERDICT_AT
	_band.anchor_bottom = VERDICT_AT
	_band.grow_vertical = Control.GROW_DIRECTION_BOTH
	_band.visible = false
	add_child(_band)


func _build_title() -> void:
	var col := Ui.column(4)
	_title = Ui.heading("", 30)
	col.add_child(_title)
	_clock = Ui.timer(36.0)
	_clock.visible = false
	col.add_child(Ui.center(_clock))
	_title_box = Ui.panel(col, Color(Ui.NIGHT, 0.9), 14)
	_place(_title_box, PRESET_CENTER_TOP, 14)


func _build_plate(p: int) -> void:
	var plate := PlayerPlate.new(p, 76.0)
	var state := Ui.label("", 20)
	state.autowrap_mode = TextServer.AUTOWRAP_OFF
	state.horizontal_alignment = plate.side()
	plate.lines.add_child(state)
	var pips := Ui.pips(Ui.PLAYER[p], 24.0)
	pips.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if p == 0 else Control.SIZE_SHRINK_END
	pips.visible = false
	plate.lines.add_child(pips)
	var number := Ui.number("", 46, Ui.CREAM)
	number.visible = false
	plate.add_inside(number)
	plate.visible = false
	add_child(plate)
	_plates.append(plate)
	_states.append(state)
	_pips.append(pips)
	_numbers.append(number)


func title(text: String, color := Ui.GOLD) -> void:
	if text != _title.text:
		_write(_title, text, 30 if text.length() < 24 else 24, 540.0)
	_title.add_theme_color_override("font_color", color)
	_title.visible = text != ""
	_title_box.visible = text != "" or _clock.visible


func note(text: String, color := Ui.CREAM) -> void:
	if text != _note.text:
		_write(_note, text, 26, 900.0)
	_note.add_theme_color_override("font_color", color)
	_note_box.visible = text != ""


func corner(player: int, player_name: String, text: String) -> void:
	_plates[player].set_player(player_name, Ui.pawn_of(player_name))
	_states[player].text = text
	_states[player].visible = text != ""
	_plates[player].visible = true


## Jména hráčů a název hry, pokud si je scéna nenapsala sama.
func sign(names: Array[String], game_title: String) -> void:
	for p in 2:
		if not _plates[p].visible:
			corner(p, names[p], "")
	if _title.text == "":
		title(game_title)


## Zbývající čas. Záporný ukazatel schová.
func clock(left: float, total: float) -> void:
	_clock.visible = left >= 0.0
	if left >= 0.0:
		_clock.show_time(left, total)
	_title_box.visible = _title.text != "" or left >= 0.0


## Body hráče. need = 0 ukáže jen číslo, záporné body ukazatel schovají.
func score(player: int, points: int, need: int) -> void:
	var windows := points >= 0 and need > 0 and need <= MOST_PIPS
	_pips[player].visible = windows
	_numbers[player].visible = points >= 0 and not windows
	if windows and (points != _pips[player].points or need != _pips[player].need):
		_pips[player].show_score(points, need)
	var text := str(points) if need == 0 else "%d/%d" % [points, need]
	if text != _numbers[player].text:
		_numbers[player].text = text
		Ui.pop(_numbers[player])
	_plates[player].visible = points >= 0 or _plates[player].visible


## Velký nápis přes střed, třeba výsledek.
func verdict(text: String, color: Color) -> void:
	var fresh := text != _verdict.text
	_verdict.text = text
	_verdict.add_theme_color_override("font_color", color)
	(_band.get_theme_stylebox("panel") as StyleBoxFlat).border_color = color
	_band.visible = text != ""
	if fresh and text != "":
		Ui.pop(_verdict)
		Ui.flicker_in(_band)


## Krátký text na jeden řádek, dlouhý se zalomí do dané šířky.
func _write(l: Label, text: String, size: int, widest: float) -> void:
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	if l is FitLabel:
		l.text_size = size
	var wide := l.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 4.0
	l.custom_minimum_size.x = minf(wide, widest)


## Okraje drží v jednom bodě, takže rám sám roste i se zmenšuje podle textu.
func _place(box: Control, preset: LayoutPreset, offset: float) -> void:
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(preset)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.offset_left = 0.0
	box.offset_right = 0.0
	box.offset_top = offset
	box.offset_bottom = offset
	box.visible = false
	add_child(box)
