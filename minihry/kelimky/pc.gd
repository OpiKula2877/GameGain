extends SceneScreen
## Podvodník míchá na sametovém stole, hráči hlídají z obou stran.

const Logic := preload("res://minihry/kelimky/logic.gd")
const EYE := Vector3(0, 6.1, 8.5)
const AIM := Vector3(0, 1.6, 0)
const PLACE := Vector3(4.35, 0, 0.9)
const SIZE := 1.75
## Špička prstu míří ke kelímku ze strany, aby nezakryla kuličku.
const HAND := Vector3(0.45, 0.46, 0.42)
const HAND_TILT := 0.5
## Kdy po odhalení padne rozsudek. Ruce už leží a kelímek je nahoře.
const TELL_AFTER := 1.0

var table: KelimkyTable

var _crook: Pawn
var _hands: Array[Node3D] = []
var _hand_places: Array[int] = [-1, -1]
var _last := {}
var _phase := ""
## Čas od posledního pohledu.
var _frame := 0.0


func _build() -> void:
	look(EYE, AIM)
	world.add_child(KelimkyStall.new())
	Look.add(world, "kelimky_stul", Vector3(0, 0, 0.2))
	table = KelimkyTable.new()
	world.add_child(table)
	for p in 2:
		var side := -1.0 if p == 0 else 1.0
		actor(p, Vector3(side * PLACE.x, 0, PLACE.z), -side * 0.75, SIZE)
		var hand := Look.add(world, "kelimky_ruka", Vector3.ZERO, 0.0, 0.9)
		hand.rotation = Vector3(0, 0.0 if p == 1 else PI, -HAND_TILT)
		Look.paint(hand, Ui.PLAYER[p])
		hand.visible = false
		_hands.append(hand)
	crowd([Vector3(0, 0, -2.35), Vector3(-6.6, 0, -1.6), Vector3(6.6, 0, -1.6)] as Array[Vector3], 0.0, 1.5)
	_crook = fans.pop_front()
	_crook.scale = Vector3.ONE * 2.0
	_crook.wear("kelimky_cylindr", 0.95)
	_crook.reach("vpred")
	fans[0].rotation.y = 0.5
	fans[1].rotation.y = -0.5
	spot(Vector3(0, 8.5, 4.0), Vector3(0, 1, 0.3), Color("ffe6bc"), 5.0, 30.0)
	for side: float in [-1.0, 1.0]:
		spot(Vector3(side * 2.0, 7.0, 7.0), Vector3(side * PLACE.x, 1.2, PLACE.z), Color("ffdcb0"), 3.4, 22.0, false)
	spot(Vector3(0, 6.0, 2.0), Vector3(0, 2.0, -2.4), Color("ffd09a"), 3.0, 24.0, false)


## Nad kterým místem je ruka hráče, -1 nikde.
func hand_at(player: int) -> int:
	return _hand_places[player]


func _update(view: Dictionary) -> void:
	var first := _last.is_empty()
	_last = view
	table.show_view(view, _frame)
	_frame = 0.0
	title("Kolo %d z %d" % [view.round + 1, Logic.SWAPS.size()], Ui.CREAM)
	clock(view.left if view.phase == "volba" else -1.0, view.total)
	for p in 2:
		_show_plate(view, p)
	if view.phase != _phase:
		_phase = view.phase
		_enter(view, not first)
	var since: float = view.total - view.left
	if news("told", view.phase == "konec" or (view.phase == "odhaleni" and since >= TELL_AFTER)) and view.phase == "odhaleni":
		_tell(view)


func _show_plate(view: Dictionary, p: int) -> void:
	# Body naskočí, až když je vidět kulička.
	var early: bool = view.phase == "odhaleni" and view.total - view.left < TELL_AFTER
	score(p, view.scores[p] - (view.gain[p] if early else 0))
	var text := "hlídá"
	if view.phase == "volba":
		text = "má jasno" if view.answered[p] else "váhá"
	elif view.phase in ["odhaleni", "konec"]:
		text = ("%.2f s" % view.times[p]).replace(".", ",") if view.guesses[p] >= 0 else "bez tipu"
	corner(p, text)
	if news("answered%d" % p, view.answered[p]) and view.answered[p] and view.phase == "volba":
		pop(pawns[p].position + Vector3(0, 2.3, 0.4), "Mám!", Ui.PLAYER[p], 0.42)
		pawns[p].hop()


func _enter(view: Dictionary, animated: bool) -> void:
	match _phase:
		"ukaz":
			note("Pod kterým je kulička? Hlídej ji." if view.round == 0 else ("Od teď čtyři kelímky." if view.round == 3 else "Zase o kousek rychleji."))
			for p in 2:
				_put_hand(p, -1, false)
				pawns[p].slump(false)
		"michani":
			note("Bez podvádění. Prý.")
		"volba":
			note("Kde je kulička? Klepni na telefonu.", Ui.GOLD)
		"odhaleni":
			note("")
			for p in 2:
				_put_hand(p, view.guesses[p], animated)
		"konec":
			note("")
			for p in 2:
				_put_hand(p, view.guesses[p], false)
			var a: int = view.scores[0]
			var b: int = view.scores[1]
			present({winner = -1 if a == b else (0 if a > b else 1)})
			if a == b:
				_crook.celebrate()


## Oba můžou ukazovat na stejný kelímek, každý má proto svou stranu.
func _put_hand(p: int, place: int, animated: bool) -> void:
	_hand_places[p] = place
	_hands[p].visible = place >= 0
	if place < 0:
		return
	var side := -1.0 if p == 0 else 1.0
	var at := KelimkyTable.slot(place, _last.count) + Vector3(side * HAND.x, HAND.y, HAND.z)
	_hands[p].position = at
	if animated:
		_hands[p].position = at + Vector3(side * 0.8, 2.2, 0.6)
		create_tween().tween_property(_hands[p], "position", at, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _tell(view: Dictionary) -> void:
	var at := KelimkyTable.slot(view.right, view.count)
	Look.burst(world, at + Vector3(0, 0.4, 0.3), [Color("20c8b4"), Ui.GOLD] as Array[Color], 40, 3.6, 0.08, true, 0.9)
	for p in 2:
		if view.gain[p] > 0:
			pop(pawns[p].position + Vector3(0, 2.4, 0.5), "+%d" % view.gain[p], Ui.PLAYER[p], 0.62)
			pawns[p].celebrate()
		else:
			pawns[p].slump()
	if view.gain == [0, 0]:
		_crook.celebrate()
		pop(at + Vector3(0, 0.9, 0.9), "NIKDO!", Ui.ROSE, 0.55)
	else:
		cheer(1.0)


func _process(delta: float) -> void:
	super(delta)
	_frame += delta
	if _last.is_empty():
		return
	# Při míchání se podvodník kýve, nezávisle na tom, kde je kulička.
	var busy: bool = _last.phase == "michani"
	_crook.sway(sin(_age * 9.0) * 0.07 if busy else 0.0)
	_crook.stride(1.5 if busy else 0.0, delta)
