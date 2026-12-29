extends PhoneGame
## Plánek dvora na celý telefon. Výsledek ukáže až ve chvíli, kdy figurky na PC dojdou.

const Logic := preload("res://minihry/cesta_domu/logic.gd")

var _map: CestaMap


func _build() -> void:
	var frame := AspectRatioContainer.new()
	frame.ratio = CestaYard.HALF.x / CestaYard.HALF.y
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map = CestaMap.new()
	_map.stroke.connect(_send_stroke)
	frame.add_child(_map)
	add_child(frame)


## Po zaškobrtnutí telefonu se bodů sejde víc, pošlou se po dávkách, které PC přijme.
func _send_stroke(fingers: PackedVector2Array, start: bool) -> void:
	var keep := ceili(fingers.size() / float(Logic.MOST_POINTS * 3))
	var out := PackedVector2Array()
	for i in fingers.size():
		if i == 0 or i == fingers.size() - 1 or i % keep == 0:
			out.append(fingers[i])
	for i in range(0, out.size(), Logic.MOST_POINTS):
		send_live({draw = out.slice(i, i + Logic.MOST_POINTS), start = start and i == 0})


func _update(view: Dictionary) -> void:
	_map.color = color()
	_map.show_yard(view.stops, view.blocks)
	_map.enabled = view.phase == "kresli" and not view.answered[me]
	if view.phase == "kresli":
		news("done", false)
		_map.show_route(view.route, view.answered[me])
		_guide(view)
		return
	var done: bool = view.phase == "konec" or view.left <= Logic.SHOW_SECONDS - Logic.ARRIVE
	var fresh := news("done", done)
	if not done:
		_map.show_result([[view.routes[me], color(), PackedByteArray()]])
		say("Na cestě…", "Koukej na PC.", color())
		return
	_map.show_result([[view.routes[1 - me], Ui.PLAYER[1 - me], view.common[1 - me]], [view.routes[me], color(), view.common[me]]])
	_tell(view)
	if fresh:
		TouchControl.buzz(240 if view.shares[-1] >= Logic.SHARE else 70)


func _guide(view: Dictionary) -> void:
	var left := "Kolo %d ze %d, zbývá %d s" % [view.index + 1, view.rounds, ceili(view.left)]
	var route := _map.route
	if route.home:
		say("Doma!", "Druhý snad trefí taky.", Ui.LEAF)
	elif route.points.is_empty():
		say("Kudy domů?", left)
	elif route.tired():
		say("Nohy už nejdou", "Dotkni se čáry a kus umaž.", Ui.ROSE)
	else:
		var next := route.missing()
		say(["Teď zelenou", "Teď fialovou", "A teď domů!"][next], left, [CestaMap.HALVES[0], CestaMap.HALVES[1], Ui.GOLD][next])


func _tell(view: Dictionary) -> void:
	var sum := "Celkem %d %%, potřeba %d %%" % [roundi(view.done * 100), roundi(view.need * 100)]
	if view.phase == "konec":
		var good: bool = view.done >= view.need
		say("Oba doma!" if good else "Příště taxíkem", sum, Ui.LEAF if good else Ui.ROSE)
	elif view.answered != [true, true]:
		say("Noc venku", sum, Ui.ROSE)
	else:
		say("%d %% spolu" % roundi(view.shares[-1] * 100), sum, Ui.LEAF if view.shares[-1] >= Logic.SHARE else Ui.GOLD)
