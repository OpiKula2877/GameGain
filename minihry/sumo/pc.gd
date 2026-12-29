extends SceneScreen
## Obývák, ve kterém jsou figurky velké jako hračky. Kocour na opěradle všechno sleduje.

const SEAT_HEIGHT := 1.76
## Poloměr lyžin z modelu. Podle něj se gauč při naklonění odvaluje po podlaze.
const ROCKER := 12.0
const LEAN := 0.15
const PAWN_SIZE := 1.35
const GRAVITY := 16.0

var _couch: Node3D
var _cat_head: Node3D
var _tv: OmniLight3D
var _view := {}
var _tilt := 0.0
## Rychlost padajícího hráče, null znamená, že stojí na gauči.
var _flight: Array = [null, null]
var _landed: Array[bool] = [false, false]
var _drop: Array[float] = [0.0, 0.0]


func _build() -> void:
	look(Vector3(0, 6.3, 10.2), Vector3(0, 2.15, -0.3))
	Look.add_indoor(world, Color("c9a0b8"), 0.42)
	_room()
	_couch = Node3D.new()
	world.add_child(_couch)
	Look.add(_couch, "sumo_gauc")
	Look.add(_couch, "sumo_kocour_telo", Vector3(-1.6, 3.42, -2.3))
	_cat_head = Look.add(_couch, "sumo_kocour_hlava", Vector3(-2.45, 4.2, -2.1))
	for p in 2:
		actor(p, Vector3(1.7 * (-1.0 if p == 0 else 1.0), SEAT_HEIGHT, 0), 0.0, PAWN_SIZE, _couch)


func _room() -> void:
	Look.plate(world, "drevo", Vector2(40, 26), 0.3, Color(0.62, 0.40, 0.28))
	var rug := Look.plate(world, "vlna", Vector2.ONE, 0.5, Color("5d7f8f"))
	var disc := CylinderMesh.new()
	disc.top_radius = 7.4
	disc.bottom_radius = 7.5
	disc.height = 0.1
	disc.radial_segments = 64
	rug.mesh = disc
	rug.scale.z = 0.62
	rug.position = Vector3(0, 0.03, 1.0)
	Look.add(world, "sumo_stena", Vector3(0, 0, -5.2))
	Look.add(world, "panelak", Vector3(-9.5, -4.0, -17.0), 0.35, 3.4)
	Look.add(world, "sumo_lampa", Vector3(-8.0, 0, -2.6))
	lamp(Vector3(-7.6, 4.6, -1.6), Color("ffb45e"), 5.0, 11.0)
	var shelf := Shapes.add(world, Shapes.box(Vector3(7.4, 0.24, 1.3)), Color("6b3a1f"), Vector3(6.9, 4.4, -4.5))
	shelf.material_override = Look.surface("drevo", shelf.material_override)
	crowd([Vector3(4.4, 4.52, -4.3), Vector3(5.9, 4.52, -4.3), Vector3(7.4, 4.52, -4.3), Vector3(8.9, 4.52, -4.3)], 0.0, 1.25)
	var colors: Array[Color] = [Color("f0a828"), Color("3f8fc4"), Color("d8475c"), Color("7bb84a"), Color("8d5cc4")]
	var places: Array[Vector3] = [Vector3(-5.6, 0, 0.6), Vector3(5.6, 0, 0.4), Vector3(-4.6, 0, 3.0), Vector3(-2.3, 0, 3.6), Vector3(0.1, 0, 3.7),
			Vector3(2.5, 0, 3.5), Vector3(4.8, 0, 2.9), Vector3(-6.6, 0, 2.5), Vector3(6.8, 0, 2.3)]
	for i in places.size():
		Look.paint(Look.add(world, "sumo_polstar", places[i], i * 1.3, 1.25), colors[i % colors.size()])
	spot(Vector3(3.5, 11.0, 7.5), Vector3(0, 1.5, 0), Color("ffe2bd"), 15.0, 34.0)
	_tv = lamp(Vector3(0, 2.6, 8.5), Color("6f9dff"), 2.0, 12.0)


func _update(view: Dictionary) -> void:
	show_rounds(view)
	if news("round", view.round) or (_view.is_empty() and view.phase == "pripravit"):
		_climb_back()
	for p in 2:
		if news("ram%d" % p, view.rams[p]):
			_ram(p)
		if news("hit%d" % p, view.hits[p]):
			_blow(p)
		if view.out[p] and _flight[p] == null:
			_tip_over(p, view)
	if news("bumps", view.bumps):
		for p in 2:
			pawns[p].squash(0.35)
	_view = view
	if view.phase == "konec" or (view.phase == "ukaz" and maxi(view.scores[0], view.scores[1]) >= view.need):
		present({winner = -1 if view.scores[0] == view.scores[1] else int(view.scores[1] > view.scores[0])})


func _climb_back() -> void:
	present({})
	for p in 2:
		_flight[p] = null
		_landed[p] = false
		_drop[p] = 3.0 + p * 0.8
		pawns[p].reparent(_couch, false)
		pawns[p].scale = Vector3.ONE * PAWN_SIZE
		pawns[p].rotation = Vector3.ZERO
		pawns[p].rise()
		pawns[p].slump(false)


func _ram(p: int) -> void:
	pawns[p].reach("vpred", 0.08)
	Look.burst(_couch, pawns[p].position + Vector3(0, 0.15, 0), [Color("f2d3e2"), Color("ffffff")] as Array[Color], 14, 2.2, 0.12, false, 0.5)


func _blow(p: int) -> void:
	var at := pawns[p].global_position + Vector3(0, 1.0, 0)
	pop(at + Vector3(0, 0.6, 0), ["PRÁSK!", "BUM!", "ŽUCH!"][_random.randi() % 3], Ui.PLAYER[1 - p], 0.7)
	Look.burst(world, at, [Color.WHITE, Color("ffe9f2"), Color("ffd35e")] as Array[Color], 46, 5.0, 0.13, false, 1.1)
	pawns[p].squash()
	shake(0.6)


## Hráč přepadl. Dál letí sám, logika už ho nepočítá.
func _tip_over(p: int, view: Dictionary) -> void:
	var speed: Vector2 = view.vel[p]
	if speed.length() < 2.6:
		speed = speed.normalized() * 2.6 if speed.length() > 0.1 else Vector2(0, 2.6)
	_flight[p] = Vector3(speed.x, 3.6, speed.y).limit_length(5.6)
	pawns[p].reparent(world)
	pawns[p].reach("nahoru", 0.1)
	if view.last == 1 - p and view.scores[1 - p] < view.need:
		pawns[1 - p].hop()
		cheer(1.2)


func _process(delta: float) -> void:
	super(delta)
	_tv.light_energy = 1.7 + 0.7 * sin(_age * 9.0) * sin(_age * 2.3)
	if _view.is_empty():
		return
	_tilt = Smooth.num(_tilt, _view.tilt, 14.0, delta)
	var a := _tilt * LEAN
	_couch.transform = Transform3D(Basis(Vector3.BACK, -a), Vector3(ROCKER * (a - sin(a)), ROCKER * (1.0 - cos(a)), 0))
	for p in 2:
		if _flight[p] == null:
			_stand(p, delta)
		elif not _landed[p]:
			_fly(p, delta)
	_watch(delta)


func _stand(p: int, delta: float) -> void:
	var pawn := pawns[p]
	var at: Vector2 = _view.pos[p]
	if _drop[p] > 0.0:
		_drop[p] -= delta * 7.0
		if _drop[p] <= 0.0:
			_drop[p] = 0.0
			pawn.squash()
	pawn.position = Vector3(at.x, SEAT_HEIGHT + _drop[p], at.y)
	if _view.phase == "konec" or _view.phase == "ukaz":
		pawn.stride(0.0, delta)
		pawn.rotation.y = Smooth.angle(pawn.rotation.y, 0.0, 6.0, delta)
		return
	pawn.face(_view.facing[p], delta, 14.0)
	pawn.stride((_view.vel[p] as Vector2).length() if _view.phase == "hra" else 0.0, delta)
	var shaky := absf(at.x) > 2.95 or at.y > 1.2
	pawn.reach("vpred" if _view.ramming[p] else ("stranou" if shaky else "klid"), 0.12)


func _fly(p: int, delta: float) -> void:
	var pawn := pawns[p]
	var speed: Vector3 = _flight[p]
	speed.y -= GRAVITY * delta
	_flight[p] = speed
	pawn.position += speed * delta
	pawn.rotate_object_local(Vector3.RIGHT, delta * 5.0)
	if pawn.position.y > 0.85:
		return
	_landed[p] = true
	pawn.position.y = 0.85
	pawn.rotation = Vector3.ZERO
	pawn.fall()
	pawn.squash()
	shake(0.8)
	Look.burst(world, pawn.position, [Color.WHITE, Color("ffe9c2"), Color("f7ecd3")] as Array[Color], 70, 5.5, 0.14, false, 1.6)


## Kocour otáčí hlavou za tím, kdo je blíž pádu.
func _watch(delta: float) -> void:
	var who := 0 if absf(_view.pos[0].x) > absf(_view.pos[1].x) else 1
	var to := _couch.to_local(pawns[who].global_position) - _cat_head.position
	_cat_head.rotation.y = Smooth.angle(_cat_head.rotation.y, clampf(atan2(to.x, to.z), -1.2, 1.2), 5.0, delta)
	_cat_head.rotation.x = Smooth.num(_cat_head.rotation.x, 0.35, 4.0, delta)
