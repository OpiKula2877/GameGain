extends PhoneGame
## Jedno velké tlačítko. Každé klepnutí zastaví další válec, okénka nad ním ukazují, co padlo.

var _stops: SlotStops
var _button: HoldButton


func _build() -> void:
	_stops = SlotStops.new()
	add_child(_stops)
	_button = HoldButton.new("STOP")
	_button.pressed_down.connect(func() -> void: send({tap = true}))
	add_child(_button)


func _update(view: Dictionary) -> void:
	_stops.color = color()
	_stops.stopped = view.stopped
	_button.color = color()
	_button.enabled = view.phase == "hra"
	if news("stopped", view.stopped):
		TouchControl.buzz(60)
	match view.phase:
		"priprava":
			say("Připrav se", "Koukej na válce na PC.", Ui.CREAM)
		"hra":
			say("%d. válec" % (view.stopped.find(-1) + 1), "Klepni, až to přijde.", color())
		_:
			say(["Nic.", "Dva stejné", "Tři stejné!", "Tři koruny!"][view.points], "Body: %d ze 3" % view.points, Ui.LEAF if view.points > 0 else Ui.ROSE)
