class_name Hud
extends Control
## Horní lišta s hráči, titulek události a bublina moderátora.

var _panels: Array[Dictionary] = []
var _round: Label
var _brawl: Label
var _title: Label
var _title_box: PanelContainer
var _bubble: PanelContainer
var _line: Label


func _init() -> void:
	Ui.fill(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top := Ui.row(20)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 20
	top.offset_right = -20
	top.offset_top = 16
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	top.add_child(_player_panel(0))
	var middle := Ui.column(2)
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_round = Ui.label("", 28)
	_brawl = Ui.label("", 20, Ui.GOLD)
	middle.add_child(_round)
	middle.add_child(_brawl)
	for l: Label in [_round, _brawl]:
		_outline(l, 10)
	top.add_child(middle)
	top.add_child(_player_panel(1))

	_title = Ui.label("", 46)
	_title_box = Ui.panel(_title, Color(Ui.NIGHT, 0.86), 24)
	_title_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_title_box.custom_minimum_size.x = 620
	_title_box.offset_left = -310
	_title_box.offset_right = 310
	_title_box.offset_top = 170
	_title_box.visible = false
	add_child(_title_box)

	_line = Ui.label("", 26, Ui.NIGHT)
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var col := Ui.column(2)
	var who := Ui.label("MC BONGO", 16, Color("a0502a"))
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(who)
	col.add_child(_line)
	_bubble = Ui.panel(col, Ui.CREAM, 18)
	_bubble.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_bubble.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bubble.offset_left = 24
	_bubble.offset_right = 24 + 760
	_bubble.offset_bottom = -20
	_bubble.offset_top = -20
	_bubble.visible = false
	add_child(_bubble)


func _outline(l: Label, size: int) -> void:
	l.add_theme_constant_override("outline_size", size)
	l.add_theme_color_override("font_outline_color", Ui.NIGHT)


func _player_panel(player: int) -> Control:
	var col := Ui.column(2)
	var name_label := Ui.label("", 26, Ui.PLAYER[player])
	var money := Ui.label("", 24)
	var puffs := Ui.label("", 18, Ui.MUTED)
	for l: Label in [name_label, money, puffs]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if player == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		col.add_child(l)
	_panels.append({name = name_label, money = money, puffs = puffs})
	var p := Ui.panel(col, Color(Ui.NIGHT, 0.86), 16)
	p.custom_minimum_size.x = 340
	return p


## `before` jsou Palice a prachy před bonusy, ať panel neprozradí finále.
func refresh(s: GameState, before: Array = []) -> void:
	for i in 2:
		var p := s.players[i]
		_panels[i].name.text = p.name
		var clubs: int = p.clubs if before.is_empty() else before[i].clubs
		_panels[i].money.text = "%s   %d prachů" % [GameFlow.clubs_text(clubs), p.money]
		_panels[i].puffs.text = "hozeno potahů: %d" % p.puffs
	_round.text = "Kolo %d" % s.round if s.round > 0 else ""
	var interval: int = s.settings.interval
	var left := interval - s.round % interval if s.round % interval != 0 else 0
	_brawl.text = "Rvačka po tomhle kole" if left == 0 else "Rvačka za %d" % (left + 1)
	_brawl.visible = s.round > 0 and before.is_empty()


func show_title(text: String, color := Ui.CREAM) -> void:
	_title.text = text
	_title.add_theme_color_override("font_color", color)
	_title_box.visible = text != ""


func say(text: String) -> void:
	if text != "":
		_line.text = text
		_bubble.visible = true


func hush() -> void:
	_bubble.visible = false
