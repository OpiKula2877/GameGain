extends PadGame
## Joystick míří, tlačítko střílí. Kruh kolem tlačítka je nabíjení.

const NAMES := {"plechovka": "Plechovka! +1", "kachna": "Kachna! +2", "mala": "Malá kachna! +3", "trpaslik": "TRPASLÍK! +5"}


func _build() -> void:
	add_score()
	stick.moved.connect(func(way: Vector2) -> void: send_live({x = way.x, y = way.y}))
	add_button("PAL!").pressed_down.connect(func() -> void: send({fire = true}))


func _update(view: Dictionary) -> void:
	say_rounds(view, "MIŘ!", NAMES.get(view.last[me], "Vedle." if view.fired[me] > 0 else ""))
	button.charge = view.charge[me]
	if news("fired", view.fired[me]) and view.last[me] != "":
		TouchControl.buzz(300 if view.last[me] == "trpaslik" else 90)
