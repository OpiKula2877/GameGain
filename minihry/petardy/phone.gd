extends PadGame
## Joystick, petarda a malý přehled toho, co má hráč po kapsách. Kruh kolem tlačítka ukazuje, kdy bude další.

const KIT := {petarda = "vec_petarda", dosah = "vec_kanystr", boty = "vec_bota"}

var _counts := {}


func _build() -> void:
	add_score()
	var pocket := Ui.row(6)
	pocket.alignment = BoxContainer.ALIGNMENT_CENTER
	for kind: String in KIT:
		var slot := Ui.column(0)
		slot.add_child(Ui.center(Ui.picture(KIT[kind], 50.0)))
		_counts[kind] = Ui.number("", 24)
		slot.add_child(Ui.center(_counts[kind]))
		pocket.add_child(slot)
	middle.add_child(pocket)
	stick.moved.connect(func(way: Vector2) -> void: send_live({x = way.x, y = way.y}))
	add_button("PETARDA").pressed_down.connect(func() -> void: send({put = true}))


func _update(view: Dictionary) -> void:
	say_rounds(view, "ODPAL!")
	button.charge = view.charge
	for kind: String in KIT:
		_counts[kind].text = str(view.kit[me][kind])
	if news("found", view.found[me]):
		TouchControl.buzz(60)
	if news("hits", view.hits[me]):
		TouchControl.buzz(320)
