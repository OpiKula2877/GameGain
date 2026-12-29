extends PhoneGame
## Mřížka obrázků z vrat. Zavřené garáže z ní zmizí.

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
			say("Která garáž?", "Co by vybral ten druhý? Zbývá %d s" % ceili(view.left))
		else:
			say("Zamčeno", "Teď už jen telepatie.", color())
		return
	var other: Array = view.choices[1 - me]
	if view.gain > 0:
		_grid.mark({view.mine[0]: Ui.LEAF})
		say("SHODA!", "Shody: %d, potřeba %d" % [view.points, view.need], Ui.LEAF)
	else:
		var marks := {}
		if view.mine != []:
			marks[view.mine[0]] = color()
		if other != []:
			marks[other[0]] = Ui.PLAYER[1 - me]
		_grid.mark(marks)
		say("Vedle!", "Shody: %d, potřeba %d" % [view.points, view.need], Ui.ROSE)
	if fresh and view.phase == "odhaleni":
		TouchControl.buzz(220 if view.gain > 0 else 60)
