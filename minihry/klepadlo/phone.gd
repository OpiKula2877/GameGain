extends PhoneGame
## Jedno velké tlačítko, rytmus je na PC. Telefon jen řekne, jak to sedlo.

var _button: HoldButton


func _build() -> void:
	add_score()
	_button = HoldButton.new("KLEP!")
	_button.pressed_down.connect(func() -> void: send({tap = true}))
	add_child(_button)


func _update(view: Dictionary) -> void:
	var go := "KLEP!"
	if view.phase == "hra" and view.hits[me] > 0:
		go = ["Vedle", "Skoro", "PŘESNĚ!", "Do prázdna"][view.grade[me]]
	say_rounds(view, go, "Koukej na kruh na koberci.")
	_button.color = color()
	_button.enabled = view.phase == "hra"
	if news("finds", view.finds[me]):
		TouchControl.buzz(260)
