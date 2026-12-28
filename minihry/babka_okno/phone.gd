extends PhoneGame
## Jedno velké tlačítko. Kdy babka kouká, telefon schválně neříká: ukázal by to později než PC a pokaždé jinak.

const BEAT := 0.1

var _clock := BabkaOknoClock.new()
var _lane: BabkaOknoLane
var _button: HoldButton
var _next_beat := 0.0


func _build() -> void:
	_lane = BabkaOknoLane.new()
	add_child(_lane)
	_button = HoldButton.new("PLIŽ SE")
	_button.pressed_down.connect(_pressed)
	_button.released.connect(_released)
	add_child(_button)


func _pressed() -> void:
	_next_beat = BEAT
	send(_stamped({hold = true}))


## Klid po postavení obrazovky nemá čas, žádný prst se přece nezvedl.
func _released(seconds: float) -> void:
	send(_stamped({hold = false}) if seconds > 0.0 else {hold = false})


func _stamped(data: Dictionary) -> Dictionary:
	if _clock.known():
		data.t = _clock.now(_local())
	return data


static func _local() -> float:
	return Time.get_ticks_usec() / 1e6


## Dokud se drží, telefon to pořád připomíná. Když zmlkne, PC figurku zastaví a nic jí nepřičte.
func _process(delta: float) -> void:
	if not _button.is_held():
		return
	_next_beat -= delta
	if _next_beat <= 0.0:
		_next_beat = BEAT
		send_live(_stamped({hold = true, beat = true}))


func _update(view: Dictionary) -> void:
	_clock.heard(view.time, _local())
	_lane.show_way(me, view.pos)
	var caught: bool = view.caught[me] > 0.0
	_button.color = Ui.ROSE if caught else color()
	_button.enabled = view.phase != "konec"
	if news("catches", view.catches[me]):
		TouchControl.buzz(380)
	match view.phase:
		"priprava":
			say(str(ceili(view.ready_in)), "Sleduj okno na PC.", Ui.CREAM)
		"konec":
			var lead := 1 if view.winner == me else (0 if view.winner == -1 else -1)
			say(["Prohra", "Remíza", "Výhra!"][lead + 1], ["Babka zdraví maminku.", "Dva keře, jedny dveře.", "Tiše jako účet za plyn."][lead + 1],
					[Ui.ROSE, Ui.GOLD, Ui.LEAF][lead + 1])
			if news("over", true):
				TouchControl.buzz(200)
		_:
			news("over", false)
			if caught:
				say("Zpátky!", "Pusť a zkus to znovu.", Ui.ROSE)
			else:
				say("Drž a pliž se", "Kouká babka? Pusť!", color())
