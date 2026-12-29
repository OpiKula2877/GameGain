extends SceneScreen
## Hejno na chviličku dosedne na střechu a uletí. Pak hráči zvednou tabulky se svými čísly
## a počítadlo ukáže, kolik jich doopravdy bylo.

const Logic := preload("res://minihry/holubi/logic.gd")
const EYE := Vector3(0, 4.9, 11.2)
const AIM := Vector3(0, 2.55, 0)
const PLACE := Vector3(4.0, HolubiRoof.WALK, 1.35)
const SIZE := 1.5
## Kdy se po zvednutí tabulek hejno vrátí.
const BACK_AFTER := 0.8
const ROLL := 1.0

var _roof: HolubiRoof
var _flock: HolubiFlock
var _signs: Array[Node3D] = []
var _numbers: Array[Label3D] = []
var _phase := ""
var _round := -1
var _told := false


func _build() -> void:
	look(EYE, AIM)
	_roof = HolubiRoof.new()
	world.add_child(_roof)
	_flock = HolubiFlock.new()
	world.add_child(_flock)
	for p in 2:
		var side := -1.0 if p == 0 else 1.0
		actor(p, Vector3(side * PLACE.x, PLACE.y, PLACE.z), -side * 0.3, SIZE)
		var board := Look.add(world, "holubi_cedule", Vector3(side * (PLACE.x - 1.25), PLACE.y + 0.35, PLACE.z + 0.35), side * 0.12, 1.15)
		Look.paint(board, Ui.PLAYER[p])
		var number := text3d(board, Vector3(0, 1.08, 0.035), 0.56, Ui.NIGHT)
		number.font = load("res://ui/pisma/Bungee-Regular.ttf")
		board.visible = false
		_signs.append(board)
		_numbers.append(number)
	crowd([Vector3(-5.9, PLACE.y, 0.75), Vector3(5.9, PLACE.y, 0.75)] as Array[Vector3], 0.0, 1.15)
	for f in fans:
		f.rotation.y = -0.35 * signf(f.position.x)


## Co stojí před střechou. Za tím by holuba nikdo neviděl.
func obstacles() -> Array[AABB]:
	var out: Array[AABB] = [AABB(HolubiRoof.BOARD + Vector3(-1.4, 0, -0.3), Vector3(3.2, 2.0, 0.6))]
	for p: Pawn in pawns + fans:
		var wide := 0.42 * p.scale.x
		out.append(AABB(p.position - Vector3(wide, 0, wide), Vector3(wide * 2.0, 1.3 * p.scale.y, wide * 2.0)))
	return out


func board_text() -> String:
	return _roof.board_text()


func sign_text(player: int) -> String:
	return _numbers[player].text if _signs[player].visible else ""


func _update(view: Dictionary) -> void:
	var first := _phase == ""
	var changed: bool = view.phase != _phase or view.round != _round
	title("Hejno %d z %d" % [view.round + 1, Logic.ROUNDS], Ui.CREAM)
	clock(view.left if view.phase == "volba" else -1.0, Logic.CHOICE_SECONDS)
	for p in 2:
		corner(p, _state_of(view, p))
		if news("ready%d" % p, view.ready[p]) and view.ready[p] and view.phase == "volba":
			pop(pawns[p].position + Vector3(0, 2.2, 0.3), "Mám!", Ui.PLAYER[p], 0.42)
			pawns[p].hop()
	if changed:
		_phase = view.phase
		_round = view.round
		_enter(view, not first)
	if _phase == "odhaleni" or _phase == "konec":
		_reveal(view, not first)


func _state_of(view: Dictionary, p: int) -> String:
	match view.phase:
		"volba":
			return "má číslo" if view.ready[p] else "počítá na prstech"
		"odhaleni", "konec":
			return "říká %d" % view.values[p] if view.values[p] >= 0 else "neříká nic"
	return "kouká"


func _enter(view: Dictionary, animated: bool) -> void:
	var sum := "Shody: %d, potřeba %d" % [view.matches, Logic.NEED]
	match _phase:
		"priprava", "ukaz", "volba":
			_told = false
			_roof.show_count(-1)
			for s in _signs:
				s.visible = false
			for p in pawns:
				p.slump(false)
	match _phase:
		"priprava":
			note("Za chvíli sem na dvě vteřiny sedne hejno." if view.round == 0 else sum)
			_flock.leave()
		"ukaz":
			note("Kolik jich je?", Ui.GOLD)
			_flock.land(HolubiRoof.seats(view.count, _random, EYE, obstacles()), _random, animated)
			for p in pawns + fans:
				p.reach("vpred")
		"volba":
			note("Nastavte oba podobné číslo. Shoda je důležitější než pravda.")
			if animated:
				_flock.leave()
				shake(0.25)
				Look.burst(world, HolubiRoof.on_slope(0, 0.6) + Vector3(0, 0.4, 0), [Color("f4efe6"), Color("a9adc0")] as Array[Color], 60, 4.5, 0.12, false, 1.4)
			for p in pawns + fans:
				p.reach("klid", 0.4)
		"odhaleni":
			note(sum if not view.hit else "Shody: %d, potřeba %d" % [view.matches - 1, Logic.NEED])
			_raise_signs(view, animated)
		"konec":
			note(sum, Ui.GOLD)
			_raise_signs(view, false)
			var good: bool = view.matches >= Logic.NEED
			present({success = good}, "Jeden holubí mozek!" if good else "Holubi se smějí")


func _raise_signs(view: Dictionary, animated: bool) -> void:
	for p in 2:
		_numbers[p].text = str(view.values[p]) if view.values[p] >= 0 else "?"
		if _signs[p].visible:
			continue
		_signs[p].visible = true
		pawns[p].reach("vpred", 0.15, 1 if p == 0 else 0)
		if animated:
			_signs[p].scale = Vector3.ONE * 0.2
			create_tween().tween_property(_signs[p], "scale", Vector3.ONE * 1.15, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Průběh odhalení podle zbývajícího času: návrat hejna, rachotící počítadlo a nakonec rozsudek.
func _reveal(view: Dictionary, animated: bool) -> void:
	var since: float = Logic.SHOW_SECONDS - view.left if _phase == "odhaleni" else 99.0
	if since < BACK_AFTER:
		return
	if _flock.seats.size() != view.count or _flock.sitting() + _flock.flying() == 0:
		_flock.land(HolubiRoof.seats(view.count, _random, EYE, obstacles()), _random, animated and since < 99.0)
	var rolled := clampf((since - BACK_AFTER) / ROLL, 0.0, 1.0)
	_roof.show_count(roundi(view.count * rolled))
	if since < Logic.TELL_AFTER or _told:
		return
	_told = true
	if _phase == "konec" or not animated:
		return
	_roof.ding()
	note("Shody: %d, potřeba %d" % [view.matches, Logic.NEED], Ui.LEAF if view.hit else Ui.CREAM)
	pop(_roof.bell() + Vector3(0, 0.5, 0.4), {"": "SHODA!", "nic": "NĚKDO SPAL", "daleko": "KAŽDÝ JINAK", "mimo": "VEDLE JAK TA JEDLE"}[view.why],
			Ui.LEAF if view.hit else Ui.ROSE, 0.62)
	for p in pawns:
		if view.hit:
			p.celebrate()
			confetti(p.position + Vector3(0, 2.0, 0.4))
		else:
			p.slump()
	if view.hit:
		cheer(1.4)


func _process(delta: float) -> void:
	super(delta)
	_flock.advance(delta)
