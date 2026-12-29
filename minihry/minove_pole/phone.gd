extends VBoxContainer
## Záhon 4 x 4: nejdřív pro vlastní miny, potom pro hledání v soupeřově.

signal input(data: Dictionary)

const LAWN := Color("5f9a3c")
const SOIL := Color("6b4630")
const LIMITS := {kladeni = 30.0, hledani = 45.0, odhaleni = 4.0}

var _title: Label
var _hint: Label
var _timer: BurnTimer
var _cells: Array[ChunkyButton] = []
var _looks: Array[String] = []
var _stop: Button
var _placing := true
var _me := -1


func _init() -> void:
	add_theme_constant_override("separation", 10)
	_title = Ui.heading("", 34)
	add_child(_title)
	_hint = Ui.label("", 20)
	add_child(_hint)
	_timer = Ui.timer(34.0)
	add_child(Ui.center(_timer))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	add_child(grid)
	for i in 16:
		var b: ChunkyButton = Ui.button("", LAWN, 80)
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): input.emit({mine = i} if _placing else {cell = i}))
		grid.add_child(b)
		_cells.append(b)
		_looks.append("")
	_stop = Ui.button("Stačilo, beru body", Ui.GOLD)
	_stop.pressed.connect(func(): input.emit({stop = true}))
	add_child(_stop)


func show_view(view: Dictionary) -> void:
	_me = view.me
	_placing = view.phase == "kladeni"
	var mines: Array = view["mines_%d" % _me]
	var opened: Array = view["opened_%d" % _me]
	var done: bool = view.done[_me]
	_stop.visible = view.phase == "hledani"
	_stop.disabled = done
	_timer.visible = LIMITS.has(view.phase)
	_timer.show_time(view.left, LIMITS.get(view.phase, 1.0))
	if _placing:
		_title.text = "Schovej 3 miny"
		_hint.text = "Položeno %d ze 3. Klepnutím sebereš zpět." % mines.size()
	elif view.hit[_me] >= 0:
		_title.text = "BUM! Nula bodů."
		_hint.text = "Hřbitov má otevřeno nonstop."
	else:
		_title.text = "Body: %d" % view.scores[_me]
		_hint.text = "Zamčeno, čekáme na soupeře." if done else "Hledáš v soupeřově poli."
	for i in 16:
		var look := "trava"
		if _placing and mines.has(i):
			look = "mina"
		elif not _placing and opened.has(i):
			look = "mince"
		elif not _placing and view.hit[_me] == i:
			look = "vybuch"
		_cells[i].disabled = not _placing and (done or look != "trava")
		_paint(i, look)


func _paint(i: int, look: String) -> void:
	if look == _looks[i]:
		return
	var first := _looks[i] == ""
	_looks[i] = look
	var b := _cells[i]
	var color: Color = {trava = LAWN, mina = Ui.PLUM.lightened(0.15), mince = SOIL, vybuch = Ui.ROSE}[look]
	b.paint(color)
	b.paint_locked(color if look != "trava" else LAWN.darkened(0.35))
	b.show_picture({trava = "", mina = "mina", mince = "mince", vybuch = "mina"}[look], 8.0)
	if not first and look != "trava":
		Ui.pop(b.picture_node())
