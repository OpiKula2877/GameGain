class_name Hud
extends Control
## Mapa: štítky hráčů, kolo, nadpis události a MC Bongo z obecního rozhlasu.

## Delší text než tohle už písmo štítů neunese.
const LONG_TITLE := 48

var _panels: Array[Dictionary] = []
var _round: Label
var _brawl: Label
var _round_box: Control
var _title: Label
var _title_box: PanelContainer
var _bubble: Control
var _line: Label


func _init() -> void:
	Ui.fill(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for p in 2:
		_add_player(p)
	_build_round()
	_title = Ui.heading("", 42)
	_title.custom_minimum_size.x = 620
	_title_box = Ui.neon_panel(_title, Ui.NEON, 24)
	_title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_title_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	# Okraje v jednom bodě: rám sám roste i se zmenšuje podle textu.
	_title_box.offset_left = 0
	_title_box.offset_right = 0
	_title_box.offset_top = 150
	_title_box.offset_bottom = 150
	_title_box.visible = false
	add_child(_title_box)
	_build_bubble()


func _add_player(player: int) -> void:
	var plate := PlayerPlate.new(player)
	var goods := Ui.row(16)
	goods.alignment = BoxContainer.ALIGNMENT_BEGIN if player == 0 else BoxContainer.ALIGNMENT_END
	var clubs := Ui.clubs(0, 38.0)
	var money := Ui.money(0, 34.0)
	var puffs := Ui.puffs(0, 34.0)
	for c: Control in [clubs, money, puffs]:
		goods.add_child(c)
	plate.lines.add_child(goods)
	add_child(plate)
	_panels.append({plate = plate, clubs = clubs, money = money, puffs = puffs})


func _build_round() -> void:
	var col := Ui.column(0)
	_round = Ui.number("", 34, Ui.CREAM)
	_brawl = Ui.label("", 20, Ui.GOLD)
	_brawl.autowrap_mode = TextServer.AUTOWRAP_OFF
	Ui.glow(_brawl, 24)
	col.add_child(_round)
	col.add_child(_brawl)
	_round_box = col
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	col.grow_horizontal = Control.GROW_DIRECTION_BOTH
	col.offset_top = 20
	add_child(col)


func _build_bubble() -> void:
	_bubble = Control.new()
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_bubble.visible = false
	add_child(_bubble)
	_line = Ui.label("", 25, Ui.INK)
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_line.custom_minimum_size = Vector2(560, 60)
	var speech := Ui.panel(_line, Ui.CREAM, 20)
	speech.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speech.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	speech.grow_vertical = Control.GROW_DIRECTION_BEGIN
	speech.offset_left = 166
	speech.offset_right = 166
	speech.offset_top = -28
	speech.offset_bottom = -28
	_bubble.add_child(speech)
	# Ocásek bubliny k trychtýři.
	var tail := Polygon2D.new()
	tail.polygon = PackedVector2Array([Vector2(170, -100), Vector2(136, -88), Vector2(170, -70)])
	tail.color = Ui.CREAM
	_bubble.add_child(tail)
	var speaker := Ui.picture("tlampac", 158.0)
	speaker.position = Vector2(4, -160)
	_bubble.add_child(speaker)
	var who := Ui.badge("MC Bongo", Ui.ROSE, 15)
	who.position = Vector2(20, -34)
	_bubble.add_child(who)


## `before` jsou Palice a prachy před bonusy, ať panel neprozradí finále.
func refresh(s: GameState, before: Array = []) -> void:
	for i in 2:
		var p := s.players[i]
		var panel := _panels[i]
		panel.plate.set_player(p.name, p.pawn)
		panel.plate.set_lit(s.round == 0 or not before.is_empty() or s.current == i)
		panel.clubs.value = p.clubs if before.is_empty() else before[i].clubs
		panel.money.value = p.money
		panel.puffs.value = p.puffs
	_round.text = "Kolo %d" % s.round if s.round > 0 else ""
	var interval: int = s.settings.interval
	var left := interval - s.round % interval if s.round % interval != 0 else 0
	_brawl.text = "Rvačka po tomhle kole" if left == 0 else "Rvačka za %d" % (left + 1)
	_brawl.visible = s.round > 0 and before.is_empty()


func show_title(text: String, color := Ui.CREAM) -> void:
	var fresh := text != _title.text
	_title.text = text
	_title.add_theme_color_override("font_color", color)
	var long := text.length() > LONG_TITLE
	_title.add_theme_font_override("font", ThemeDB.fallback_font if long else Ui.sign_font())
	(_title as FitLabel).text_size = 30 if long else (42 if text.length() < 26 else 34)
	_title_box.add_theme_stylebox_override("panel", Ui.neon(color if color != Ui.CREAM else Ui.NEON, Color(Ui.NIGHT, 0.92), 24))
	_title_box.visible = text != ""
	if fresh and text != "":
		Ui.pop(_title_box, 0.85)


func say(text: String) -> void:
	if text != "":
		_line.text = text
		_bubble.visible = true
		Ui.flicker_in(_bubble)


func hush() -> void:
	_bubble.visible = false
