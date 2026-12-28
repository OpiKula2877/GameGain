extends SceneScreen
## Vozíky na parkovišti hypermarketu. Celé hřiště je pořád vidět, na vyhlášení se kamera přiblíží.

const Logic := preload("res://minihry/voziky/logic.gd")
const EYE := Vector3(0, 12.4, 9.0)
const AIM := Vector3(0, 0, -0.55)
const COIN := 2.1
const CAR := 1.52
## Kam se vozíky na konci dokutálí.
const STAGE := Vector2(0.55, 0.9)
const ASIDE := Vector2(2.95, -0.5)
const TIE := Vector2(1.9, 0.8)

var _view := {}
var _lot: VozikyLot
var _carts: Array[VozikyCart] = []
## Číslo mince → uzel.
var _coins := {}
var _car: Node3D
var _spots: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _turns: Array[float] = [0.0, PI]


func _build() -> void:
	look(EYE, AIM)
	Look.add_evening(world, 0.002)
	_lot = VozikyLot.new()
	world.add_child(_lot)
	var sign := text3d(world, Vector3(0, 4.5, -7.72), 1.55, Color("fff3d6"))
	sign.font = load("res://ui/pisma/Bungee-Regular.ttf")
	sign.text = "HYPERDRAHO"
	for side: float in [-1.0, 1.0]:
		lamp(Vector3(side * 8.4, 4.2, -4.2), Color("ffdca0"), 2.2, 9.0)
	lamp(Vector3(0, 2.4, -6.6), Color("ffd08a"), 2.2, 7.0)
	for p in 2:
		var figure := actor(p, Vector3.ZERO, 0.0, VozikyCart.RIDER)
		world.remove_child(figure)
		_carts.append(VozikyCart.new(p, figure))
		world.add_child(_carts[p])
	_car = Look.add(world, "auto", Vector3(0, 0, 40), 0.0, CAR)
	Look.tint(_car, "lak_auto", Color("d8433a"))
	for x: float in [-0.38, 0.38]:
		var beam := SpotLight3D.new()
		beam.position = Vector3(x, 0.5, 1.2)
		beam.rotation = Vector3(-0.12, PI, 0)
		beam.light_color = Color("ffe9b0")
		beam.light_energy = 6.0
		beam.spot_range = 9.0
		beam.spot_angle = 26.0
		_car.add_child(beam)
	_car.visible = false
	crowd([Vector3(-6.4, 0.02, -6.3), Vector3(-3.2, 0.02, -6.5), Vector3(3.2, 0.02, -6.5), Vector3(6.4, 0.02, -6.3)], 0.0, 1.15)


func _update(view: Dictionary) -> void:
	show_rounds(view)
	title("Vozíky", Ui.CREAM)
	_say(view)
	_sync_coins(view.coins)
	for p in 2:
		_carts[p].fill(view.scores[p])
		var before: int = _view.scores[p] if not _view.is_empty() else view.scores[p]
		if view.scores[p] > before:
			_took(p, view.scores[p] - before, view)
		if news("burst%d" % p, view.bursts[p]):
			pawns[p].squash(0.35)
		if news("hit%d" % p, view.hits[p]):
			_spilled(p, before - view.scores[p], view)
	if news("bumps", view.bumps):
		shake(0.2)
	if news("warning", view.car.warning > 0.0) and view.car.warning > 0.0:
		pop(Vector3(0, 1.2, -view.car.way * 3.2), "TÚT TÚÚÚT!", Ui.ROSE, 0.75)
	if _view.is_empty():
		_place(view, 1.0)
	_view = view
	if view.phase == "ukaz" or view.phase == "konec":
		_finale(view)


func _say(view: Dictionary) -> void:
	if view.phase != "hra":
		note("")
	elif view.car.warning > 0.0 or view.car.driving:
		note("Pozor, zkratka! Pryč ze žlutého pruhu.", Ui.ROSE)
	elif view.coins.values().any(func(c: Dictionary) -> bool: return c.worth > 1):
		note("Prasátko má v břiše pět mincí.", Ui.GOLD)
	elif view.left < 10.0:
		note("Za chvíli zavíráme.", Ui.GOLD)
	else:
		note("")


func _at(p: int, height: float) -> Vector3:
	return Vector3(clampf(_spots[p].x, -6.4, 6.4), height, maxf(_spots[p].y, -2.4))


func _took(p: int, worth: int, view: Dictionary) -> void:
	var big := worth >= VozikyCoins.PIG
	pop(_at(p, 1.7), "+%d" % worth, Ui.GOLD if big else Ui.PLAYER[p], 1.0 if big else 0.6)
	Look.burst(world, Vector3(view.pos[p].x, 0.9, view.pos[p].y), [Color("ffd35e"), Color.WHITE] as Array[Color], 40 if big else 8, 2.6, 0.08, true, 0.5)
	if big:
		cheer(0.6)


func _spilled(p: int, lost: int, view: Dictionary) -> void:
	_carts[p].bounce()
	var run_over: bool = view.car.driving and absf(view.pos[p].x) < 2.0
	lost = maxi(lost, 0)
	# Rána do prázdného vozíku nápis nemá, za chvíli by jich byla plná obrazovka.
	if run_over:
		pop(_at(p, 1.9), "ZKRATKA!", Ui.ROSE, 0.8)
	elif lost > 0:
		pop(_at(p, 1.9), ["CINK!", "SYPE SE!", "DRNC!"][_random.randi() % 3], Ui.PLAYER[1 - p], 0.65)
	Look.burst(world, Vector3(view.pos[p].x, 0.9, view.pos[p].y), [Color("ffd35e"), Color("ffb03a"), Color.WHITE] as Array[Color], 14 + 14 * lost, 5.0, 0.12, true, 0.8)
	shake(0.35 + 0.12 * lost)
	cheer(0.6)


func _sync_coins(coins: Dictionary) -> void:
	for id: int in coins:
		var c: Dictionary = coins[id]
		if not _coins.has(id):
			var pig: bool = c.worth > 1
			var node := Look.add(world, "voziky_prasatko" if pig else "mince", Vector3.ZERO, id * 0.7, 1.15 if pig else COIN)
			_coins[id] = node
			if _seen.has("bumps") and c.fly <= 0.0:
				node.scale *= 0.1
				create_tween().tween_property(node, "scale", Vector3.ONE * (1.15 if pig else COIN), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var k: float = 1.0 - c.fly / VozikyCoins.FLIGHT
		var flat: Vector2 = c.from.lerp(c.pos, k)
		_coins[id].position = Vector3(flat.x, 0.06 + sin(k * PI) * 1.7 + (1.0 - k) * 0.7, flat.y)
	for id: int in _coins.keys():
		if not coins.has(id):
			_coins[id].free()
			_coins.erase(id)


func _place(view: Dictionary, delta: float) -> void:
	for p in 2:
		if _outcome.is_empty():
			_spots[p] = view.pos[p]
			_turns[p] = view.heading[p]
		_carts[p].move(Vector3(_spots[p].x, 0, _spots[p].y), _turns[p], view.vel[p] if _outcome.is_empty() else Vector2.ZERO, view.burst[p] and _outcome.is_empty(), delta)


func _finale(view: Dictionary) -> void:
	var winner := -1 if view.scores[0] == view.scores[1] else int(view.scores[1] > view.scores[0])
	if _outcome == {winner = winner}:
		return
	present({winner = winner})
	travel(Vector3(0, 5.7, 7.9), Vector3(0, 1.6, 0.1), 1.1)
	if winner >= 0:
		get_tree().create_timer(0.8).timeout.connect(func() -> void: confetti(pawns[winner].global_position + Vector3(0, 2.0, 0.3)))
	for node: Node3D in _coins.values():
		create_tween().tween_property(node, "scale", Vector3.ONE * 0.01, 0.4)
	for p in 2:
		var side := -1.0 if p == 0 else 1.0
		# Vítěz stojí uprostřed, poražený vedle něj, remízu si oba užijí spolu.
		var goal := TIE * Vector2(side, 1)
		_carts[p].beside = -side
		if winner >= 0:
			goal = STAGE * Vector2(-side, 1) if p == winner else ASIDE * Vector2(side, 1)
			_carts[p].beside = side if p == winner else -side
		var from_spot := _spots[p]
		var from_turn := _turns[p]
		var turn := angle_difference(from_turn, PI / 2.0 + 0.2 * side)
		create_tween().tween_method(func(k: float) -> void:
			_spots[p] = from_spot.lerp(goal, k)
			_turns[p] = from_turn + turn * k, 0.0, 1.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	_place(_view, delta)
	for node: Node3D in _coins.values():
		node.rotation.y += delta * 2.2
	var car: Dictionary = _view.car
	_car.visible = car.driving
	_car.position = Vector3(0, 0, car.y)
	_car.rotation.y = 0.0 if car.way > 0.0 else PI
	_lot.follow(car.warning, car.driving, delta)
