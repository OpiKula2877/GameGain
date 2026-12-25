extends VBoxContainer

signal input(data: Dictionary)

var _title: Label
var _hint: Label
var _cells: Array[Button] = []
var _stop: Button
var _placing := true
var _me := -1


func _init() -> void:
	add_theme_constant_override("separation", 12)
	_title = Ui.label("", 32, Ui.GOLD)
	add_child(_title)
	_hint = Ui.label("", 20, Ui.MUTED)
	add_child(_hint)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	add_child(grid)
	for i in 16:
		var b := Ui.button("", Ui.PLUM, 80)
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): input.emit({mine = i} if _placing else {cell = i}))
		b.add_theme_color_override("font_disabled_color", Ui.NIGHT)
		grid.add_child(b)
		_cells.append(b)
	_stop = Ui.button("Stačilo, beru body", Ui.GOLD)
	_stop.pressed.connect(func(): input.emit({stop = true}))
	add_child(_stop)


func show_view(view: Dictionary) -> void:
	if view.phase == "kladeni" or view.phase == "hledani":
		_me = 0 if view.has("mines_0") else 1
	_placing = view.phase == "kladeni"
	var mines: Array = view["mines_%d" % _me]
	var opened: Array = view["opened_%d" % _me]
	var done: bool = view.done[_me]
	_stop.visible = view.phase == "hledani"
	_stop.disabled = done
	if _placing:
		_title.text = "Schovej 3 miny (%d/3)" % mines.size()
		_hint.text = "Klepnutím položíš nebo sebereš. %d s" % ceili(view.left)
	elif view.hit[_me] >= 0:
		_title.text = "BUM! Nula bodů."
		_hint.text = "Hřbitov má otevřeno nonstop."
	else:
		_title.text = "Body: %d" % view.scores[_me]
		_hint.text = "Zamčeno, čekáme na soupeře." if done else "Hledáš v soupeřově poli. %d s" % ceili(view.left)
	for i in 16:
		var color := Ui.PLUM.lightened(0.12)
		var text := ""
		if _placing and mines.has(i):
			color = Ui.ROSE
			text = "X"
		elif not _placing and opened.has(i):
			color = Ui.LEAF
			text = "+1"
		elif not _placing and view.hit[_me] == i:
			color = Ui.ROSE
			text = "BUM"
		_cells[i].text = text
		_cells[i].disabled = not _placing and done
		for state in ["normal", "hover", "disabled"]:
			_cells[i].add_theme_stylebox_override(state, Ui.box(color, 14, 4))
