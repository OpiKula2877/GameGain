extends VBoxContainer
## Čtyři obrázky. Oba mají tajně klepnout na stejný.

signal input(data: Dictionary)

const ROUNDS := 5
const NEED := 3
const SECONDS := 12.0

var _round: Label
var _timer: BurnTimer
var _matches: Pips
var _line: Label
var _grid: GridContainer
var _tiles := {}
var _shown := {}


func _init() -> void:
	add_theme_constant_override("separation", 14)
	var top := Ui.row(12)
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	_round = Ui.number("", 24)
	top.add_child(_round)
	_timer = Ui.timer(34.0)
	top.add_child(_timer)
	_matches = Ui.pips(Ui.LEAF, 24.0)
	top.add_child(_matches)
	add_child(top)
	_line = Ui.heading("", 27)
	_line.custom_minimum_size.y = 66
	add_child(_line)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	add_child(_grid)


func show_view(view: Dictionary) -> void:
	_round.text = "%d/%d" % [view.index + 1, ROUNDS]
	_matches.show_score(view.matches, NEED)
	var choosing: bool = view.phase == "vyber"
	_timer.modulate.a = 1.0 if choosing else 0.0
	if choosing:
		_timer.show_time(view.left, SECONDS)
	var state := {index = view.index, options = view.options, phase = view.phase, mine = view.get("mine", ""),
			choices = view.get("choices", ["", ""])}
	if state == _shown:
		return
	if state.index != _shown.get("index", -1) or state.options != _shown.get("options", []):
		_deal(view.options)
	_shown = state
	if choosing:
		_show_choice(state.mine)
	else:
		_show_reveal(state.choices, view.me)


func _deal(options: Array) -> void:
	Ui.clear(_grid)
	_tiles.clear()
	for id: String in options:
		var b := Ui.tile(id, Ui.PLUM.lightened(0.1))
		b.pressed.connect(func(): input.emit({choice = id}))
		_grid.add_child(b)
		_tiles[id] = b


func _show_choice(mine: String) -> void:
	_line.text = "Vyber to samé co druhý" if mine == "" else "Zamčeno. Teď mysli nahlas, ale potichu."
	_line.add_theme_color_override("font_color", Ui.GOLD)
	for id: String in _tiles:
		_mark(id, Ui.GOLD if id == mine else Ui.PLUM.lightened(0.1), mine != "", mine != "" and id != mine)


## Vlastní volba svítí barvou hráče, cizí barvou druhého, shoda zeleně.
func _show_reveal(choices: Array, me: int) -> void:
	var same: bool = choices[0] == choices[1] and choices[0] != ""
	_line.text = "Jedna mysl!" if same else "Mozky mimo dosah"
	_line.add_theme_color_override("font_color", Ui.LEAF if same else Ui.ROSE)
	for id: String in _tiles:
		var color := Ui.PLUM.lightened(0.1)
		if choices.has(id):
			color = Ui.LEAF if same else Ui.PLAYER[choices.find(id)]
		_mark(id, color, true, not choices.has(id))
		if choices.has(id):
			var whose := "Oba" if same else ("Ty" if choices[me] == id else "Druhý")
			_label_tile(_tiles[id], whose)
			Ui.pop(_tiles[id], 0.85)
	if same:
		Input.vibrate_handheld(80)


func _mark(id: String, color: Color, locked: bool, faded: bool) -> void:
	var b: ChunkyButton = _tiles[id]
	b.disabled = locked
	b.paint(color)
	b.paint_locked(color)
	b.modulate = Color(0.5, 0.45, 0.65) if faded else Color.WHITE


func _label_tile(tile: Control, text: String) -> void:
	var tag := Ui.badge(text, Ui.CREAM, 20)
	tile.add_child(tag)
	tag.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	tag.position = Vector2(8, 8)
