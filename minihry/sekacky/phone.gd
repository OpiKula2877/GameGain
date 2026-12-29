extends PadGame
## Jen joystick. Uprostřed je vidět, kolik louky komu patří.

var _bar: LawnBar


func _build() -> void:
	stick.moved.connect(func(way: Vector2) -> void: send_live({x = way.x, y = way.y}))
	_bar = LawnBar.new()
	middle.add_child(_bar)


func _update(view: Dictionary) -> void:
	say_rounds(view, "SEKEJ!", "%d %% louky" % view.share[me])
	_bar.show_share(view.share[me], view.share[1 - me], color(), Ui.PLAYER[1 - me])
	if news("bumps", view.bumps[me]):
		TouchControl.buzz(110)
