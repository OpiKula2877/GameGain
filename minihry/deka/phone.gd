extends PhoneGame
## Posuvník říká, kam má hráč doběhnout se svým koncem deky.

var _meter: BlanketMeter
var _slider: SliderBar
var _known := false


func _build() -> void:
	_meter = BlanketMeter.new()
	add_child(_meter)
	_slider = SliderBar.new()
	_slider.custom_minimum_size.y = 170
	_slider.slid.connect(func(value: float) -> void: send_live({x = value}))
	add_child(_slider)
	# Pod posuvníkem zbude místo na dlaň.
	var rest := Control.new()
	rest.custom_minimum_size.y = 60
	add_child(rest)


func _update(view: Dictionary) -> void:
	_slider.color = color()
	# Jen poprvé. Pak už má pravdu prst a pohled z PC by posuvník vracel.
	if not _known:
		_known = true
		_slider.value = view.aim
	_meter.show_blanket(view.players, me, view.taut)
	var score := "Zachráněno %d z %d, rozbito %d" % [view.saved.size(), view.need, view.lost]
	if news("saved", view.saved.size()):
		TouchControl.buzz(60)
	if news("lost", view.lost):
		TouchControl.buzz(260)
	match view.phase:
		"pripravit":
			say(str(ceili(view.ready_in)), "Držíš %s konec deky." % ["levý", "pravý"][me], Ui.CREAM)
		"konec":
			if view.saved.size() >= view.need:
				say("Zachráněno!", score, Ui.LEAF)
			else:
				say("Samé střepy", score, Ui.ROSE)
		_:
			if view.taut:
				say("Chytej!", score, color())
			else:
				say("Napni to!", score, Ui.ROSE)
