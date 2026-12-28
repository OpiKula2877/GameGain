extends PhoneGame
## Osm přísad, vybírají se tři. Po odhalení jsou společné zeleně, zbytek barvou toho, kdo si je objednal.

const Logic := preload("res://minihry/pizza/logic.gd")

var _grid: PictureGrid


func _build() -> void:
	_grid = PictureGrid.new()
	_grid.chosen.connect(func(ids: Array[String]) -> void: send({pick = ids}))
	add_child(_grid)


func _update(view: Dictionary) -> void:
	_grid.color = color()
	_grid.set_items(view.order.map(func(id: String) -> Dictionary: return {id = id, picture = "vec_" + id}), Logic.PICKS)
	_grid.show_choice(view.mine)
	var fresh := news("phase", view.phase)
	if view.phase == "volba":
		_grid.mark({})
		if view.mine == []:
			say("Vyber 3 přísady", "Ty, které by vybral i druhý. %d s" % ceili(view.left))
		else:
			say("Objednáno", "Kuchař už si ťuká na čelo.", color())
		return
	_show_order(view)
	if fresh and view.phase == "odhaleni":
		TouchControl.buzz([40, 90, 160, 260][view.gain])


func _show_order(view: Dictionary) -> void:
	var both := Logic.shared(view.choices[0], view.choices[1])
	var marks := {}
	for p in 2:
		for id: String in view.choices[p]:
			marks[id] = Ui.LEAF if both.has(id) else Ui.PLAYER[p]
	_grid.mark(marks)
	var sum := "Společných: %d, potřeba %d" % [view.points, view.need]
	if view.phase == "konec":
		var good: bool = view.points >= view.need
		say("Dobrou chuť!" if good else "Nejí se", sum, Ui.LEAF if good else Ui.ROSE)
	else:
		say(["Nic společného", "Jedna společná", "Dvě společné!", "Všechny tři!"][view.gain], sum, [Ui.ROSE, Ui.GOLD, Ui.LEAF, Ui.LEAF][view.gain])
