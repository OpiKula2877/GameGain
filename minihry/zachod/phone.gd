extends PadGame
## Chodec má páku přes celý telefon a jinak nic. Navigátor má plán bytu, kde vidí chodce i kocoura,
## a jediné, co může dělat, je mluvit.

var _plan := ZachodPlan.new()
var _bumps := Ui.pips(Ui.ROSE, 30.0)


func _build() -> void:
	stick.moved.connect(func(way: Vector2) -> void: send_live({x = way.x, y = way.y}))
	middle.add_child(Ui.center(_bumps))
	_plan.size_flags_stretch_ratio = 2.6
	_row.add_child(_plan)
	_row.move_child(_plan, 0)
	_show_role(true)


## Schovaná páka pustí prst, navigátorovi nemá co dělat.
func _show_role(walking: bool) -> void:
	stick.visible = walking
	_plan.visible = not walking
	middle.custom_minimum_size.x = 190 if walking else 150


func _update(view: Dictionary) -> void:
	_show_role(view.walking)
	if not view.walking:
		_plan.show_plan(view, Ui.PLAYER[1 - me])
	_bumps.show_score(view.bumps, 3)
	if news("bumps", view.bumps):
		TouchControl.buzz(350 if view.walking else 160)
	match view.phase:
		"pripravit":
			say(str(ceili(view.ready_in)), "Jdeš potmě" if view.walking else "Raď, kudy na záchod", Ui.CREAM)
		"konec":
			if view.why == "zachod":
				say("Úleva!", "Teď ještě zpátky.", Ui.LEAF)
			elif view.why == "mama":
				say("Máma!", "Dělej, že spíš.", Ui.ROSE)
			else:
				say("Pozdě", "Hadr je v komoře.", Ui.ROSE)
		_:
			say("JDI!" if view.walking else "RAĎ!", ["Rány: 0 ze 3", "Rány: 1 ze 3", "Ještě jedna a máma vstane"][mini(view.bumps, 2)], color())
