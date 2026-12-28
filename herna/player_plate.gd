class_name PlayerPlate
extends PanelContainer
## Štítek hráče v rohu obrazovky PC: okno s portrétem, jméno a pod ním, co si kdo přidá.

var lines: VBoxContainer
var window: PortraitWindow

var _player: int
var _name: Label
var _row: HBoxContainer
var _lit := true


func _init(player: int, portrait_size := 84.0) -> void:
	_player = player
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dress()
	_row = Ui.row(12)
	add_child(_row)
	window = Ui.portrait("", portrait_size, Ui.PLAYER[player])
	window.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lines = Ui.column(2)
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	_name = Ui.number("", 21, Ui.PLAYER[player])
	_name.horizontal_alignment = side()
	lines.add_child(_name)
	for c: Control in ([window, lines] if player == 0 else [lines, window]):
		_row.add_child(c)
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT if player == 0 else Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_END if player == 0 else Control.GROW_DIRECTION_BEGIN
	offset_left = 16 if player == 0 else -16
	offset_right = offset_left
	offset_top = 14
	offset_bottom = 14


func side() -> HorizontalAlignment:
	return HORIZONTAL_ALIGNMENT_LEFT if _player == 0 else HORIZONTAL_ALIGNMENT_RIGHT


## Velký údaj na vnitřní straně štítku.
func add_inside(c: Control) -> void:
	_row.add_child(c)
	if _player == 1:
		_row.move_child(c, 0)


func set_player(player_name: String, pawn_id: String) -> void:
	if _name.text != player_name:
		_name.text = player_name
		window.set_pawn(pawn_id)
	_name.visible = player_name != ""
	window.visible = pawn_id != ""


## Rozsvícený rám má ten, kdo je na řadě.
func set_lit(lit: bool) -> void:
	if lit != _lit:
		_lit = lit
		_dress()


func _dress() -> void:
	add_theme_stylebox_override("panel", Ui.neon(Ui.PLAYER[_player], Color(Ui.NIGHT, 0.9), 14, _lit))
