extends PadGame
## Kocour má páku a skok a kouká na PC. Myš má navíc uprostřed plánek, protože na PC většinou není vidět.

var _map: KocourMap


func _build() -> void:
	add_score()
	_map = KocourMap.new()
	_map.visible = false
	middle.add_child(_map)
	stick.moved.connect(func(way: Vector2) -> void: send_live({x = way.x, y = way.y}))
	add_button("SKOK").pressed_down.connect(func() -> void: send({fire = true}))


func _update(view: Dictionary) -> void:
	var mouse: bool = view.mouse_player == me
	# Konec druhého poločasu je konec hry, nadpis se řídí celkovým skóre.
	if view.round == view.rounds - 1:
		view = view.merged({rounds = 1}, true)
	_lay_out(mouse and view.phase != "konec" and not (view.phase == "ukaz" and view.rounds == 1))
	button.text = "ÚPRK" if mouse else "SKOK"
	button.charge = view.charge
	if view.has("map"):
		_map.color = color()
		_map.show_map(view.map)
	_headline(view, mouse)
	if news("eaten", view.eaten) and mouse:
		TouchControl.buzz(45)
	if news("caught", view.caught):
		TouchControl.buzz(380 if mouse else 140)
	if mouse and news("seen", view.map.seen) and view.map.seen:
		TouchControl.buzz(90)
	if news("role", mouse):
		TouchControl.buzz(200)


## Plánek potřebuje místo, skóre myš vidí na PC.
func _lay_out(with_map: bool) -> void:
	_map.visible = with_map
	_score.visible = not with_map
	_sub.visible = not with_map
	var wide := clampf(size.x * 0.46, 330.0, 430.0)
	_map.set_width(wide)
	middle.custom_minimum_size.x = wide if with_map else 190.0


func _headline(view: Dictionary, mouse: bool) -> void:
	if view.phase == "ukaz" and view.round == 0:
		say("Teď kocour" if mouse else "Teď myš", "Role se prohazují", Ui.GOLD)
	elif view.phase == "pripravit":
		var left := ceili(view.ready_in)
		say("Myš za %d" % left if mouse else "Kocour", "Lov začne za %d" % left, Ui.CREAM)
	elif not mouse:
		say_rounds(view, "LOV!", "Sleduj světlo a hluk")
	else:
		say_rounds(view, "")
		if view.phase == "hra":
			if view.map.down:
				say("Au. Mínus dva.", "", Ui.ROSE)
			elif view.map.seen:
				say("Vidí tě!", "", Ui.ROSE)
			else:
				say("Potichu", "", color())
