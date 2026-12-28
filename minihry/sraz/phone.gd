extends PhoneGame
## Mapa s osmi místy. Výsledek ukáže až ve chvíli, kdy figurky na PC doběhnou.

const Logic := preload("res://minihry/sraz/logic.gd")

var _map: SrazMap


func _build() -> void:
	_map = SrazMap.new()
	_map.chosen.connect(func(ids: Array[String]) -> void: send({pick = ids}))
	add_child(_map)


func _update(view: Dictionary) -> void:
	_map.color = color()
	_map.show_map(view.places, view.turn)
	_map.enabled = view.phase == "volba" and view.mine == []
	var pins: Array = [] if view.mine == [] else [[view.mine[0], color()]]
	if view.phase == "volba":
		_map.show_pins(pins)
		news("met", false)
		if view.mine == []:
			say("Kde se sejdem?", "Sraz %d ze %d, zbývá %d s" % [view.index + 1, view.rounds, ceili(view.left)])
		else:
			say("Zapíchnuto", "Teď už jen doufat.", color())
		return
	var met: bool = view.phase == "konec" or view.left <= Logic.SHOW_SECONDS - Logic.ARRIVE
	var fresh := news("met", met)
	if not met:
		_map.show_pins(pins)
		say("Na cestě…", "Koukej na PC.", color())
		return
	if view.choices[1 - me] != []:
		pins.append([view.choices[1 - me][0], Ui.PLAYER[1 - me]])
	_map.show_pins(pins, view.gain == Logic.MEETING)
	_tell(view)
	if fresh:
		TouchControl.buzz([60, 130, 260][view.gain])


func _tell(view: Dictionary) -> void:
	var points := "Body: %d, potřeba %d" % [view.points, view.need]
	if view.phase == "konec":
		if view.points >= view.need:
			say("Konečně spolu!", points, Ui.LEAF)
		else:
			say("Tak zase jindy", points, Ui.ROSE)
	elif view.gain == Logic.MEETING:
		say("SETKÁNÍ!", points, Ui.LEAF)
	elif view.gain == Logic.HEARD:
		say("Haló, tady!", points, Ui.GOLD)
	elif view.mine == []:
		say("Zaspáno", points, Ui.ROSE)
	else:
		say("Nikde nikdo", points, Ui.ROSE)
