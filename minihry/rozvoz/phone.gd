extends PadGame
## Řidič má páku a klakson, spolujezdec brzdu vlevo a plyn vpravo. V půlce se telefony prohodí.

var _pie: RozvozPie
var _brake: HoldButton
var _gas: HoldButton


func _build() -> void:
	_pie = RozvozPie.new()
	middle.add_child(_pie)
	stick.moved.connect(func(way: Vector2) -> void: send_live({x = way.x}))
	add_button("TÚT!").pressed_down.connect(func() -> void: send({horn = true}))
	_brake = _pedal("BRZDA", "brake")
	_row.move_child(_brake, 0)
	_gas = _pedal("PLYN", "gas")
	_show_controls(true)


func _pedal(text: String, key: String) -> HoldButton:
	var pedal := HoldButton.new(text)
	pedal.pressed_down.connect(func() -> void: send({key: true}))
	pedal.released.connect(func(_seconds: float) -> void: send({key: false}))
	_row.add_child(pedal)
	return pedal


## Schovaný prvek pustí prst, takže ze staré role nezůstane nic zmáčknuté.
func _show_controls(driving: bool) -> void:
	stick.visible = driving
	button.visible = driving
	_brake.visible = not driving
	_gas.visible = not driving


func _update(view: Dictionary) -> void:
	_show_controls(view.driving)
	_gas.color = Ui.LEAF
	_brake.color = Ui.ROSE
	button.charge = view.horn
	_pie.show_slices(view.slices)
	if news("driving", view.driving):
		TouchControl.buzz(420)
	if news("lost", view.lost):
		TouchControl.buzz(220)
	match view.phase:
		"pripravit":
			say(str(ceili(view.ready_in)), "Máš řídítka" if view.driving else "Máš plyn a brzdu", Ui.CREAM)
		"stridani":
			say("STŘÍDÁNÍ!", "Teď řídíš a troubíš" if view.driving else "Teď máš plyn a brzdu", Ui.GOLD)
		"konec":
			if view.why == "dovezeno":
				say("Dovezeno!", "Uvnitř je skoro teplá.", Ui.LEAF)
			elif view.why == "prazdno":
				say("Prázdno!", "Zbyl jen mastný papír.", Ui.ROSE)
			else:
				say("Pozdě", "Zákazník si dal rohlík.", Ui.ROSE)
		_:
			say("ŘIĎ!" if view.driving else "ŠLAP!", "Tobě točí páka" if view.driving else "Do zatáčky uber", color())
