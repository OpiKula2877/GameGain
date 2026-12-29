extends PhoneGame
## Jedno velké veslo: tah dolů je záběr.

var _oar: SwipeArea


func _build() -> void:
	_oar = SwipeArea.new("ZABER!")
	_oar.ways = ["dolu"]
	_oar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_oar.swiped.connect(func(way: String, _speed: float) -> void:
		if way == "dolu":
			send({row = true}))
	add_child(_oar)


func _update(view: Dictionary) -> void:
	_oar.color = color()
	_oar.enabled = view.phase == "plavba"
	if news("holes", view.holes):
		TouchControl.buzz(260)
	match view.phase:
		"pripravit":
			say("Levý bok" if me == 0 else "Pravý bok", "Tvoje vesla točí loď %s." % ("doprava" if me == 0 else "doleva"), color())
		"plavba":
			say("Levý bok" if me == 0 else "Pravý bok", "Díry: %d, ještě %d a plavete." % [view.holes, view.spare + 1], color())
		"konec":
			match view.why:
				"molo":
					say("Na molu!", "Loď skoro celá." if view.holes > 0 else "Ani škrábanec.", Ui.LEAF)
				"potopa":
					say("Glo glo", "Loď má víc děr než prken.", Ui.ROSE)
				_:
					say("Pozdě", "Na molu už zhasli.", Ui.ROSE)
