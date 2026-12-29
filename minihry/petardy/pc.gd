extends SceneScreen
## Sklep paneláku shora. V kójích u zadní stěny stojí sousedi a mají názor.

const CellarView := preload("res://minihry/petardy/cellar_view.gd")
const Cellar := preload("res://minihry/petardy/cellar.gd")

const PAWN_SIZE := 1.12
const EYE := Vector3(0, 12.6, 8.0)
const AIM := Vector3(0, 0, -0.25)
const FOUND := {petarda = "PETARDA NAVÍC", dosah = "DELŠÍ RÁNA", boty = "RYCHLEJŠÍ NOHY"}

var _cellar: CellarView
var _view := {}
var _kit: Array = []


func _build() -> void:
	look(EYE, AIM)
	Look.add_indoor(world, Color("a994d8"), 0.5)
	_room()
	_cellar = CellarView.new()
	world.add_child(_cellar)
	_cellar.boomed.connect(func(_at: Vector3) -> void: shake(0.5))
	for p in 2:
		actor(p, CellarView.place(Cellar.start(p)), 0.0, PAWN_SIZE)


func _room() -> void:
	var ground := Look.plate(world, "beton", Vector2(40, 30), 0.3, Color(0.30, 0.24, 0.42))
	ground.position.y = -0.14
	Look.add(world, "petardy_stena", Vector3(0, -0.12, -5.25))
	crowd([Vector3(-5.4, -0.1, -4.55), Vector3(-1.8, -0.1, -4.55), Vector3(1.8, -0.1, -4.55), Vector3(5.4, -0.1, -4.55)], 0.0, 1.3)
	for fan in fans:
		fan.position.z = -4.62
	for side in [-1, 1]:
		_wall(Vector3(side * 6.86, 0, 0), Vector3(0.5, 0.55, 9.9))
	_wall(Vector3(0, 0, 4.86), Vector3(14.2, 0.4, 0.5))
	Look.add(world, "pracka", Vector3(-8.3, -0.14, -3.6), 0.35, 1.2)
	Look.add(world, "sud", Vector3(-8.2, -0.14, -1.2), 0.0, 1.5)
	Look.add(world, "sud", Vector3(-8.7, -0.14, 0.2), 0.0, 1.5)
	Look.add(world, "paleta", Vector3(8.6, -0.14, -0.6), 1.4, 1.1)
	Look.add(world, "petardy_krabice", Vector3(8.4, 0.05, -0.8), 0.3, 1.2)
	Look.add(world, "popelnice", Vector3(8.3, -0.14, -3.5), -0.4, 1.1)
	Look.add(world, "petardy_bedna", Vector3(-8.4, -0.14, 2.4), 0.5, 1.2)
	Look.add(world, "petardy_koje", Vector3(8.4, -0.14, 2.2), 0.1, 1.4)
	for x in [-3.6, 3.6]:
		lamp(Vector3(x, 3.6, -3.4), Color("ffb860"), 2.4, 7.5)
	lamp(Vector3(-8.0, 3.0, 2.0), Color("7f8dff"), 1.6, 7.0)
	lamp(Vector3(8.0, 3.0, 2.0), Color("ff7fb0"), 1.4, 7.0)
	spot(Vector3(-3.5, 14.0, 5.0), Vector3(0, 0, 0), Color("ffe3bd"), 8.0, 42.0)


func _wall(at: Vector3, size: Vector3) -> void:
	var brick := Shapes.add(world, Shapes.box(size), Color.WHITE, at + Vector3(0, size.y / 2.0 - 0.14, 0))
	brick.material_override = Look.world_surface("cihly", 1.1, Color(0.72, 0.52, 0.56))
	var cap := Shapes.add(world, Shapes.box(Vector3(size.x + 0.08, 0.1, size.z + 0.08)), Color.WHITE, at + Vector3(0, size.y - 0.09, 0))
	cap.material_override = Look.world_surface("beton", 0.5, Color(0.62, 0.58, 0.72))


func _update(view: Dictionary) -> void:
	show_rounds(view)
	for p in 2:
		# Scéna postavená uprostřed hry začne rovnou pravdou, figurka nedojíždí ze startu.
		if _view.is_empty():
			pawns[p].position = CellarView.place(view.pos[p])
		if news("hits%d" % p, view.hits[p]):
			_hurt(p, view)
		if news("found%d" % p, view.found[p]):
			_praise(p, view)
		# Vítěz slaví vestoje, i když ho poslední rána taky zasáhla.
		var won: bool = view.phase in ["ukaz", "konec"] and view.scores[p] > view.scores[1 - p]
		if not won and (view.stun[p] or view.scores[p] == 0):
			pawns[p].fall()
		else:
			pawns[p].rise()
		corner(p, "Petardy %d   Dosah %d   Boty %d" % [view.kit[p].petarda, view.kit[p].dosah, view.kit[p].boty])
	_kit = view.kit.duplicate(true)
	var played: float = view.total - view.left
	note("Strop povoluje. Ke středu!" if view.phase == "hra" and played > 44.0 and played < 49.0 else "", Ui.GOLD)
	if view.phase in ["ukaz", "konec"]:
		_finish(view)
	_view = view


func _hurt(p: int, view: Dictionary) -> void:
	var at := pawns[p].position + Vector3(0, 1.4, 0)
	pop(at, "AU!" if view.scores[p] > 0 else "KONEC!", Ui.PLAYER[p], 0.8)
	Look.burst(world, at, [Color("2a2030"), Color("5a4a60"), Ui.PLAYER[p]] as Array[Color], 36, 4.5, 0.14, false, 1.0)
	shake(0.95)
	cheer(1.0)


func _praise(p: int, view: Dictionary) -> void:
	for kind: String in FOUND:
		if not _kit.is_empty() and view.kit[p][kind] > _kit[p][kind]:
			pop(pawns[p].position + Vector3(0, 1.3, 0), FOUND[kind], Ui.LEAF, 0.45)
	Look.burst(world, pawns[p].position + Vector3(0, 0.5, 0), [Ui.LEAF, Ui.GOLD, Color.WHITE] as Array[Color], 22, 3.0, 0.09, false, 0.7)


## Kamera se přiblíží k vítězi. Zůstane pod nápisem, který je v horní části obrazu.
func _finish(view: Dictionary) -> void:
	var winner := -1 if view.scores[0] == view.scores[1] else int(view.scores[1] > view.scores[0])
	if _outcome.is_empty() and winner >= 0:
		var at := CellarView.place(view.pos[winner])
		var to := Vector3(clampf(at.x, -4.0, 4.0), 0.2, clampf(at.z, -2.5, 2.5) - 2.0)
		travel(to + Vector3(0, 7.4, 5.4), to, 1.3)
	present({winner = winner})


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	_cellar.show_view(_view, delta)
	var over: bool = _view.phase in ["ukaz", "konec"]
	for p in 2:
		var pawn := pawns[p]
		var goal := CellarView.place(_view.pos[p])
		# Úskok před trubkou je skok přes několik políček, ten se jen rychle dotáhne.
		pawn.position = Smooth.vec(pawn.position, goal, 26.0 if pawn.position.distance_to(goal) < 0.8 else 11.0, delta)
		if over:
			pawn.rotation.y = Smooth.angle(pawn.rotation.y, 0.0, 6.0, delta)
			pawn.stride(0.0, delta)
			pawn.visible = true
			continue
		pawn.face(_view.facing[p], delta, 18.0)
		pawn.stride((_view.vel[p] as Vector2).length() * 1.1, delta)
		pawn.visible = not _view.safe[p] or _view.stun[p] or fmod(_age, 0.2) < 0.13
