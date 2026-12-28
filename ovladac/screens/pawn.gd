extends PhoneScreen
## Panelák se šesti okny. Kdo je zabraný, má staženou roletu.

var _me := 0
var _cards := {}


func _build() -> void:
	column.add_child(Ui.heading("Kým budeš?", 38))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	column.add_child(grid)
	for p: Dictionary in Data.read("postavy"):
		var b: ChunkyButton = Ui.button("", Ui.PLUM, 150)
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): action.emit({a = "figurka", id = p.id}))
		var inside := Ui.column(4)
		inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(inside)
		inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
		inside.offset_bottom = -20
		var window := Ui.portrait(p.id, 60.0)
		window.size_flags_vertical = Control.SIZE_EXPAND_FILL
		inside.add_child(window)
		var name_label := Ui.label(p.name, 19)
		name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		inside.add_child(name_label)
		grid.add_child(b)
		_cards[p.id] = {button = b, window = window, label = name_label}


func show_view(view: Dictionary) -> void:
	_me = view.get("player", 0)
	for id: String in _cards:
		var card: Dictionary = _cards[id]
		var mine: bool = id == view.mine
		var taken: bool = id == view.taken
		card.button.disabled = taken
		card.window.blind = taken
		card.window.frame_color = Ui.PLAYER[_me] if mine else Ui.CREAM
		Ui.tint(card.button, Ui.PLAYER[_me].darkened(0.35) if mine else Ui.PLUM.lightened(0.06))
		card.label.text = "už je rozebráno" if taken else Data.pawn(id).name
		card.label.add_theme_color_override("font_color", Ui.MUTED if taken else Ui.CREAM)
