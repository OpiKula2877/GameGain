extends PhoneGame
## Jídlo létá na telefonu a prst ho krájí. Kdo je napřed, ukazují věže na PC.

const Logic := preload("res://minihry/rizky/logic.gd")

var _board: SliceBoard


func _build() -> void:
	add_score()
	_score.custom_minimum_size.y = 66
	_board = SliceBoard.new()
	_board.cut.connect(func(ids: Array) -> void: send({cut = ids}))
	add_child(_board)


func _update(view: Dictionary) -> void:
	show_score({scores = view.scores, need = 0})
	var stunned: bool = view.stun[me] > 0.0
	_board.color = color()
	_board.enabled = view.ready_in <= 0.0 and not view.over and not stunned
	_board.ringing = view.stun[me] if not view.over else 0.0
	_board.show_food(view.flying)
	if news("stunned", stunned) and stunned:
		TouchControl.buzz(400)
	if view.over:
		var lead: int = signi(view.scores[me] - view.scores[1 - me])
		say(["Prohra", "Remíza", "Výhra!"][lead + 1], ["Umýt nádobí. Všechno.", "Najedli se všichni.", "Tomu se říká večeře."][lead + 1],
				[Ui.ROSE, Ui.GOLD, Ui.LEAF][lead + 1])
	elif view.ready_in > 0.0:
		say(str(ceili(view.ready_in)), "Krájej tahem. Budík nech být.", Ui.CREAM)
	elif stunned:
		say("CRRRR!", "To nebyl řízek.", Ui.ROSE)
	else:
		say("KRÁJEJ!", "Tři naráz = bonus", color())
