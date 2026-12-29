extends PhoneGame
## Náklon telefonu a nad ním figurka na trubce, která se kácí stejně jako ta na PC.

const Logic := preload("res://minihry/zabradli/logic.gd")
## Rovina se bere těsně před startem, kdy už hráč telefon opravdu drží.
const LEVEL_BEFORE := 0.5

var tilt := Tilt.new()

var _picture := ZabradliPicture.new()
var _leveled := false


func _build() -> void:
	_picture.size_flags_stretch_ratio = 1.5
	add_child(_picture)
	tilt.tilted.connect(func(value: float) -> void: send_live({tilt = value}))
	add_child(tilt)


## Postavená znovu po výpadku nebo pauze. Vítr počká, než se najde rovina.
func _ready() -> void:
	send({rest = true})


func _update(view: Dictionary) -> void:
	tilt.color = color()
	if view.ready_in > 0.0 and view.ready_in <= LEVEL_BEFORE and not _leveled:
		tilt.recalibrate()
	_leveled = view.ready_in > 0.0 and view.ready_in <= LEVEL_BEFORE
	var down: bool = view.fallen[me] >= 0.0
	_picture.show_state(view.angle[me], down, view.wind, color())
	if news("down", down) and down:
		TouchControl.buzz(420)
	var close: bool = not down and absf(view.angle[me]) > 0.6
	if news("close", close) and close:
		TouchControl.buzz(60)
	_talk(view, down)


func _talk(view: Dictionary, down: bool) -> void:
	if view.over:
		var lead := signf(_lasted(view, me) - _lasted(view, 1 - me))
		if lead > 0.0:
			say("Výhra!", "Matrace si dá někdo jiný.", Ui.LEAF)
		elif lead < 0.0:
			say("Prohra", "Aspoň je to pod peřinou.", Ui.ROSE)
		else:
			say("Remíza", "Gravitace nenadržuje.")
	elif view.ready_in > 0.0:
		say(str(ceili(view.ready_in)), "Drž telefon rovně před sebou", Ui.CREAM)
	elif down:
		say("ŽUCH!", "Měkké. Skoro.", Ui.ROSE)
	else:
		say("DRŽ SE!" if absf(view.angle[me]) > 0.6 else "BALANCUJ!", "Nakláněj proti pádu", color())


static func _lasted(view: Dictionary, player: int) -> float:
	return view.fallen[player] if view.fallen[player] >= 0.0 else 1e6
