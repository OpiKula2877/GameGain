extends SceneScreen
## Pojistky: tmavý panelák, u skříně elektrikář a vedle návod. Za každý modul se rozsvítí patro.
## Scéna ví jen to, co PC, tedy nic z obsahu skříně ani návodu.

const Logic := preload("res://minihry/pojistky/logic.gd")

const EYE := Vector3(0.3, 3.7, 13.4)
const AIM := Vector3(0.3, 3.4, 0)
const SIZE := 1.55
const BOX_AT := Vector3(1.3, 0, 0.9)
const JOBS := {"draty": "Na řadě: dráty", "jistice": "Na řadě: jističe", "tlacitka": "Na řadě: tlačítka"}
const SHOCKS: Array[String] = ["PRSK!", "BZZZT!", "JAU!"]
const SPARKS: Array[Color] = [Color("fff6c0"), Color("ffd040"), Color("8fd8ff")]

var _house: PojistkyHouse
var _box: Node3D
var _hot: OmniLight3D
var _worker: Pawn
var _reader: Pawn
var _started := false
var _busy := false
## Čím to skončilo, prázdné za hry.
var _ending := ""
var _book: Node3D


func _build() -> void:
	look(EYE, AIM)
	_night()
	_house = PojistkyHouse.new()
	world.add_child(_house)
	_street()
	_box = Look.add(world, "pojistky_skrin", BOX_AT, 0.0, 1.25)
	_hot = lamp(BOX_AT + Vector3(0, 1.4, 1.1), Color("9fdcff"), 0.0, 5.0)
	var places: Array[Vector3] = [Vector3(-4.8, 3.95, 0.35), Vector3(4.8, 2.4, 0.35), Vector3(2.4, 5.5, 0.35)]
	crowd(places, 0.0, 0.95)


func _night() -> void:
	Look.add_night(world, 0.0)
	for node in world.get_children():
		if node is WorldEnvironment:
			node.environment.ambient_light_energy = 0.6
	# Pouliční lampa jede z jiné fáze, takže na oba hráče je vidět.
	spot(Vector3(-2.5, 6.5, 8.5), Vector3(1.4, 0.8, 1.6), Color("ffe2b0"), 5.0, 26.0)


func _street() -> void:
	var ground := Look.plate(world, "trava", Vector2(60, 30), 0.5, Color(0.42, 0.62, 0.62))
	ground.position = Vector3(0, -0.03, 2.0)
	var path := Look.plate(world, "beton", Vector2(15, 3.6), 0.42, Color(0.78, 0.74, 0.86))
	path.position = Vector3(0, 0.0, 1.8)
	for side: float in [-1.0, 1.0]:
		Look.add(world, "panelak_velky", Vector3(side * 13.5, 0, -7.0), -side * 0.3, 1.0)
	Look.add(world, "lampa", Vector3(-6.6, 0, 2.4), 0.5, 1.0)
	Look.add(world, "kontejner", Vector3(6.3, 0, 1.6), -0.3, 1.0)
	Look.add(world, "lavicka", Vector3(-5.0, 0, 2.6), 0.35, 1.1)
	Look.add(world, "pojistky_brasna", Vector3(-2.0, 0, 2.3), 0.25, 1.05)
	for i in 6:
		Look.add(world, "ker", Vector3([-6.2, -1.9, -1.0, 3.6, 4.5, 5.4][i], -0.05, 0.55), i * 1.9, 0.9 + 0.12 * (i % 3))


## Kdo je u skříně, se pozná až z prvního pohledu.
func _cast_roles(electrician: int) -> void:
	for p in 2:
		if p == electrician:
			_worker = actor(p, BOX_AT + Vector3(-1.75, 0, 0.95), 0.95, SIZE)
		else:
			_reader = actor(p, BOX_AT + Vector3(2.35, 0, 1.0), -0.35, SIZE)
	_book = Look.add(_reader, "pojistky_navod", Vector3(0, 0.34, 0.52), 0.0, 0.8)
	_book.rotation.x = -0.25
	_reader.hold(_book)
	_reader.reach("vpred")


func _update(view: Dictionary) -> void:
	var first := not _started
	if first:
		_started = true
		_cast_roles(view.electrician)
	title("Pojistky", Ui.CREAM)
	clock(-1.0 if view.over or view.ready_in > 0.0 else view.left, Logic.SECONDS)
	countdown(view.ready_in, "DO TOHO!")
	var won: bool = view.solved >= Logic.MODULES
	# Patro naskočí hned s vyřešením, logika ho počítá až po pauze.
	var floors: int = view.solved + int(view.done_in > 0.0)
	if view.over and not won:
		floors = 0
	if first or floors != _house.lit:
		_house.light(floors, first)
	if news("floors", floors) and not view.over:
		_fixed(floors)
	if news("errors", view.errors):
		_shock()
	_busy = view.ready_in <= 0.0 and view.done_in <= 0.0 and view.wrong <= 0.0 and not view.over
	_say(view)
	var ending := ""
	if view.over:
		ending = "Barák svítí!" if won else ("Vyhořelo to." if view.errors > Logic.MAX_ERRORS else "Bude se svítit svíčkou.")
	if ending != _ending:
		_ending = ending
		_finish(won, view.errors > Logic.MAX_ERRORS)


func _say(view: Dictionary) -> void:
	corner(view.electrician, "má skříň")
	corner(1 - view.electrician, "má návod")
	if view.over:
		note("")
	elif view.ready_in > 0.0:
		note("Mluvte spolu. Telefony si neukazujte.")
	elif view.errors >= Logic.MAX_ERRORS:
		note("Další chyba a shoří to celé!", Ui.ROSE)
	elif view.errors > 0:
		note("%s · chyby %d z %d" % [JOBS[view.kind], view.errors, Logic.MAX_ERRORS], Ui.GOLD)
	else:
		note(JOBS[view.kind])


func _fixed(floors: int) -> void:
	pop(Vector3(BOX_AT.x, 2.9, 2.4), "CVAK!", Ui.LEAF, 0.6)
	cheer(1.4)
	_worker.hop()
	_reader.hop()
	Look.burst(world, PojistkyHouse.window(floors - 1, 2) + Vector3(0, 0, 0.6), [Color("ffd978"), Color("fff3c8")] as Array[Color], 40, 3.0, 0.1, true)


func _shock() -> void:
	pop(Vector3(BOX_AT.x, 2.9, 2.4), SHOCKS[_random.randi() % SHOCKS.size()], Ui.ROSE, 0.7)
	Look.burst(world, BOX_AT + Vector3(0, 1.3, 0.5), SPARKS, 60, 4.2, 0.1, true)
	_hot.light_energy = 7.0
	_house.outage(0.7)
	shake(0.6)
	_worker.squash(0.8)
	_reader.squash(0.3)


func _finish(won: bool, burnt: bool) -> void:
	present({})
	if _ending == "":
		return
	travel(Vector3(1.4, 3.3, 11.6), Vector3(1.4, 3.1, 0), 1.2)
	if burnt:
		var smoke := Look.smoke(0.8, 26, 2.4, Color(0.3, 0.28, 0.36, 0.5))
		smoke.position = BOX_AT + Vector3(0, 1.9, 0.2)
		world.add_child(smoke)
	_worker.reach("klid")
	present({success = won}, _ending)
	if won:
		# Návod nad hlavu, ať je vidět, kdo to celé řídil.
		create_tween().tween_property(_book, "position", Vector3(0, 1.17, 0.12), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	super(delta)
	_hot.light_energy = maxf(0.0, _hot.light_energy - delta * 9.0)
	if not _started or _ending != "":
		return
	# Elektrikář se ve skříni hrabe, návod se rozhlíží mezi stránkou a skříní.
	_worker.reach("vpred" if _busy else "klid")
	_worker.sway(0.05 * sin(_age * 6.0) * float(_busy))
	_reader.rotation.y = Smooth.angle(_reader.rotation.y, -0.35 - 0.45 * float(_busy and sin(_age * 1.3) > 0.4), 6.0, delta)
