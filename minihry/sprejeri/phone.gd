extends PhoneGame
## Půlka zdi na celý telefon. Hlídače hlásí jen PC.

const Logic := preload("res://minihry/sprejeri/logic.gd")

var _pad: SprayPad


func _build() -> void:
	var frame := AspectRatioContainer.new()
	frame.ratio = SprayStencil.W / float(SprayStencil.H)
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad = SprayPad.new()
	_pad.sprayed.connect(func(at: Vector2) -> void: send_live({x = at.x, y = at.y}))
	_pad.lifted.connect(func() -> void: send({off = true}))
	frame.add_child(_pad)
	add_child(frame)


func _update(view: Dictionary) -> void:
	_pad.color = color()
	_pad.enabled = view.phase == "hra"
	_pad.show_wall(view.kind, me, view.paint)
	if news("caught", view.caught[me]):
		TouchControl.buzz(450)
	var state := "Ty %d %%, parťák %d %%, cíl %d %%" % [roundi(view.done[me] * 100), roundi(view.done[1 - me] * 100), roundi(Logic.NEED * 100)]
	match view.phase:
		"pripravit":
			say(str(ceili(view.ready_in)), "Tvoje je %s půlka." % ["levá", "pravá"][me], Ui.CREAM)
		"hra":
			if view.over > Logic.MOST_OVER * 0.6:
				say("Moc vedle!", state, Ui.ROSE)
			elif view.done[me] >= Logic.NEED:
				say("Tvoje sedí!", state, Ui.LEAF)
			else:
				say("Stříkej!", state, color())
		_:
			var good: bool = view.done.min() >= Logic.NEED and view.over <= Logic.MOST_OVER
			say("Galerie!" if good else "Čmáranice", state, Ui.LEAF if good else Ui.ROSE)
