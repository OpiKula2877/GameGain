extends PhoneGame
## Velké kolečko s číslem, pod ním doladění po jednom a potvrzení. Hejno je jen na PC.

const Logic := preload("res://minihry/holubi/logic.gd")

var _dial: PigeonDial
var _minus: HoldButton
var _plus: HoldButton
var _done: HoldButton
var _round := -1


func _build() -> void:
	_dial = PigeonDial.new(1, Logic.MAX_VALUE, 1)
	_dial.changed.connect(func(value: int) -> void: send_live({value = value}))
	add_child(_dial)
	var row := Ui.row(8)
	row.custom_minimum_size.y = 170
	add_child(row)
	_minus = _small("−")
	_done = HoldButton.new("HOTOVO")
	_done.size_flags_stretch_ratio = 1.6
	_done.pressed_down.connect(func() -> void: send({value = _dial.value, done = true}))
	_plus = _small("+")
	_minus.pressed_down.connect(func() -> void: _dial.step(-1))
	_plus.pressed_down.connect(func() -> void: _dial.step(1))
	for b: HoldButton in [_minus, _done, _plus]:
		row.add_child(b)


func _small(text: String) -> HoldButton:
	var b := HoldButton.new(text)
	b.custom_minimum_size = Vector2(90, 90)
	return b


func _update(view: Dictionary) -> void:
	# Během kola má pravdu prst, z PC se číslo bere jen poprvé.
	if view.round != _round:
		_round = view.round
		_dial.set_value(view.get("mine", view.start))
	var open: bool = view.phase == "volba" and not view.ready[me]
	for c: TouchControl in [_dial, _minus, _plus, _done]:
		c.color = color()
		c.enabled = open
	var told: bool = view.phase == "konec" or (view.phase == "odhaleni" and view.left <= Logic.SHOW_SECONDS - Logic.TELL_AFTER)
	var fresh := news("told", told)
	match view.phase:
		"priprava":
			say("Oči na PC", "Hejno %d z %d. Sedí jen chviličku." % [view.round + 1, Logic.ROUNDS], Ui.CREAM)
		"ukaz":
			say("Počítej!", "Ne prstem. To druhého plete.", color())
		"volba":
			if view.ready[me]:
				say("Zapsáno", "Druhý ještě dumá.", color())
			else:
				say("Kolik? %d s" % ceili(view.left), "Hlavně stejně jako druhý.")
		_:
			if told:
				_tell(view)
			else:
				say("Sčítání…", "Holubi se vracejí na místa.", Ui.CREAM)
	if fresh and told and view.phase == "odhaleni":
		TouchControl.buzz(240 if view.hit else 60)


func _tell(view: Dictionary) -> void:
	if view.phase == "konec":
		var good: bool = view.matches >= Logic.NEED
		say("Holubí mozek!" if good else "Rozhádáno", "Shody: %d, potřeba %d" % [view.matches, Logic.NEED], Ui.LEAF if good else Ui.ROSE)
		return
	var sum := "Ty %s, druhý %s, sedělo jich %d" % [_shown(view.values[me]), _shown(view.values[1 - me]), view.count]
	say({"": "Shoda!", "nic": "Někdo spal", "daleko": "Každý jinak", "mimo": "Hodně vedle"}[view.why], sum, Ui.LEAF if view.hit else Ui.ROSE)


static func _shown(value: int) -> String:
	return str(value) if value >= 0 else "nic"
