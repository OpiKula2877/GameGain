extends PhoneGame
## Šest obrázků. Skvrna je na PC, tady se jen přiznává, co v ní kdo vidí.

var _grid: PictureGrid


func _build() -> void:
	_grid = PictureGrid.new()
	_grid.chosen.connect(func(ids: Array[String]) -> void: send({pick = ids}))
	add_child(_grid)


func _update(view: Dictionary) -> void:
	_grid.color = color()
	_grid.set_items(view.order.map(func(id: String) -> Dictionary: return {id = id, picture = "vec_" + id}), 1)
	_grid.show_choice(view.mine)
	var fresh := news("phase", view.phase)
	if view.phase == "volba":
		_grid.mark({})
		if view.mine == []:
			say("Co to je?", "Vyber, co v tom uvidí i druhý. %d s" % ceili(view.left))
		else:
			say("Zapsáno", "Doktor si to podtrhl dvakrát.", color())
		return
	var together: bool = view.gain > 0
	var marks := {}
	for p in 2:
		if view.choices[p] != []:
			marks[view.choices[p][0]] = Ui.LEAF if together else Ui.PLAYER[p]
	_grid.mark(marks)
	var sum := "Shody: %d, potřeba %d" % [view.points, view.need]
	if view.phase == "konec":
		var good: bool = view.points >= view.need
		say("Zdraví!" if good else "Na pozorování", sum, Ui.LEAF if good else Ui.ROSE)
	else:
		say("Shoda!" if together else "Každý jinak", sum, Ui.LEAF if together else Ui.ROSE)
	if fresh and view.phase == "odhaleni":
		TouchControl.buzz(220 if together else 60)
