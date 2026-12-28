extends PadGame
## Páka řídí holuba, tlačítko shazuje. Tři kapky uprostřed ukazují, kolik nákladu zbývá.

const LOAD := 3

var _drops: LoadStrip


func _build() -> void:
	add_score()
	_drops = LoadStrip.new()
	middle.add_child(_drops)
	stick.moved.connect(func(way: Vector2) -> void: send_live({x = way.x, y = way.y}))
	add_button("PLESK").pressed_down.connect(func() -> void: send({drop = true}))


func _update(view: Dictionary) -> void:
	say_rounds(view, "LEŤ!", "Miř kousek napřed")
	button.charge = view.charge
	_drops.show_load(view.load, color())
	_drops.visible = view.phase == "hra"
	if news("score", view.scores[me]):
		TouchControl.buzz(90)


## Zásoba nákladu jako řada kapek.
class LoadStrip extends Control:
	var _load := LOAD
	var _tint := Ui.GOLD


	func _init() -> void:
		custom_minimum_size = Vector2(150, 58)
		mouse_filter = Control.MOUSE_FILTER_IGNORE


	func show_load(load: int, tint: Color) -> void:
		if load != _load or tint != _tint:
			_load = load
			_tint = tint
			queue_redraw()


	func _draw() -> void:
		for i in LOAD:
			var at := Vector2(size.x / 2.0 + (i - 1) * 46.0, size.y * 0.62)
			var fill := Ui.CREAM if i < _load else Ui.PLUM
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -32), at + Vector2(14, -6), at + Vector2(-14, -6)]), fill)
			draw_circle(at, 16.0, fill, true, -1.0, true)
			draw_arc(at, 16.0, PI * 0.15, PI * 0.85, 16, _tint if i < _load else Ui.PLUM.lightened(0.15), 4.0, true)
