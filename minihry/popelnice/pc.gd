extends SceneScreen
## Pohled přes rameno z balkonů do dvora. Pytle letí od hráčů pryč, stejně jako švih na telefonu.

const Logic := preload("res://minihry/popelnice/logic.gd")

const EYE := Vector3(0, 9.4, 6.4)
const AIM := Vector3(0, 0.7, -7.0)
## Záběr na balkony před startem a po konci.
const NEAR_EYE := Vector3(0, 5.0, 8.4)
const NEAR_AIM := Vector3(0, 3.7, 0)
const FLOOR := 2.4
const ARC := 2.6
const PAWN_SIZE := 1.4
const BAG_SIZE := 1.25
## Blíž ke středu kontejneru pytel ležet nemůže, odstrčí ho.
const PUSH := 1.95
const MISSED: Array[String] = ["VEDLE!", "NA ZEM!", "HYGIENA!", "TŘÍDIT!"]

var _cart: PopelniceCart
## Pytle ve vzduchu a na zemi podle id: {node, landed}.
var _bags := {}
var _view := {}
var _near := false
var _filming := false


func _build() -> void:
	_night()
	world.add_child(PopelniceYard.new())
	for p in 2:
		var x := Logic.BALCONY[p]
		Look.paint(Look.add(world, "popelnice_balkon", Vector3(x, FLOOR, 0), PI), Ui.PLAYER[p], 0.25)
		actor(p, Vector3(x, FLOOR, 0.05), 0.0, PAWN_SIZE)
	crowd([Vector3(-8.9, 0, -8.8), Vector3(8.9, 0, -5.2), Vector3(-9.0, 0, -5.0)] as Array[Vector3], 0.0, 1.3)
	for f in fans:
		f.rotation.y = -0.9 * signf(f.position.x)
	_cart = PopelniceCart.new(spectators()[fans.size()])
	world.add_child(_cart)
	look(EYE, AIM)
	hud.sign(_names, "Popelnice")


## Teplé sodíkové světlo a zelený trávník. Měsíc jen drží obrysy.
func _night() -> void:
	Look.add_night(world, 0.004)
	for node in world.get_children():
		if node is WorldEnvironment:
			node.environment.ambient_light_color = Color("8fa39a")
			node.environment.ambient_light_energy = 0.42
			node.environment.fog_light_color = Color("6a5638")
		elif node is DirectionalLight3D and node.shadow_enabled:
			node.light_color = Color("a9c4d8")
			node.light_energy = 0.55
	for side: float in [-1.0, 1.0]:
		Look.add(world, "lampa", Vector3(side * 7.6, 0, -12.6), -side * PI / 2.0, 1.1)
		spot(Vector3(side * 7.0, 7.5, -12.0), Vector3(side * 1.5, 0, -8.0), Color("ffa640"), 11.0, 46.0, false)
		lamp(Vector3(side * 3.0, 5.4, 2.6), Color("ffd29a"), 1.8, 6.0)


func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	countdown(view.ready_in, "HÁZEJ!")
	clock(-1.0 if view.over or view.ready_in > 0.0 else view.left, Logic.SECONDS)
	note("Poslední pytle: zásah za dva!" if view.double and not view.over else ("Hoď pytel do kontejneru." if view.ready_in > 0.0 else ""), Ui.GOLD)
	for p in 2:
		score(p, view.scores[p])
		if news("throws%d" % p, view.throws[p]):
			pawns[p].reach("nahoru", 0.05)
			pawns[p].squash(0.4)
			create_tween().tween_callback(pawns[p].reach.bind("klid", 0.3)).set_delay(0.28)
	if first:
		_fill(view)
	if news("double", view.double) and view.double:
		cheer(1.5)
	_cart.alarm = view.double and not view.over
	_view = view
	_show_bags(first)
	_film(view, first)


## Po návratu do rozehrané hry jsou trefené pytle v kontejneru.
func _fill(view: Dictionary) -> void:
	for i in PopelniceCart.SLOTS.size():
		var p := i % 2
		if view.hits[p] > i / 2:
			_cart.swallow(Ui.PLAYER[p], true)
	_cart.drive(_ground(view.bin), 0.0)


func _film(view: Dictionary, first: bool) -> void:
	var near: bool = view.ready_in > 1.6
	if near and first:
		look(NEAR_EYE, NEAR_AIM)
	elif _near and not near:
		travel(EYE, AIM, 1.3)
	_near = near
	if view.over and not _filming:
		_filming = true
		var winner := -1 if view.scores[0] == view.scores[1] else int(view.scores[1] > view.scores[0])
		var x := 0.0 if winner < 0 else Logic.BALCONY[winner] * 0.85
		travel(NEAR_EYE + Vector3(x, 0, 0), NEAR_AIM + Vector3(x, 0.2, 0), 0.01 if first else 1.0)
		for pawn in pawns:
			pawn.reach("klid", 0.05)
		present({winner = winner})


func _ground(at: Vector2) -> Vector3:
	return Vector3(at.x, 0, -at.y)


# --- Pytle ---

func _show_bags(first: bool) -> void:
	var alive := {}
	for b: Dictionary in _view.bags:
		alive[b.id] = true
		if not _bags.has(b.id):
			var node := Look.add(world, "popelnice_pytel", Vector3.ZERO, b.id * 1.7, BAG_SIZE)
			Look.paint(node, Ui.PLAYER[b.owner], 0.25)
			_bags[b.id] = {node = node, landed = false}
		var bag: Dictionary = _bags[b.id]
		if b.t < 1.0:
			_fly(bag.node, b)
		elif not bag.landed:
			bag.landed = true
			_land(bag.node, b, first)
	for id: int in _bags.keys():
		if not alive.has(id):
			_bags[id].node.queue_free()
			_bags.erase(id)


func _fly(node: Node3D, b: Dictionary) -> void:
	var from := Vector3(Logic.BALCONY[b.owner], FLOOR + 1.7, -0.5)
	var k: float = b.t
	node.position = from.lerp(_ground(b.to) + Vector3(0, 0.5, 0), k) + Vector3(0, 4.0 * ARC * k * (1.0 - k), 0)
	node.rotation = Vector3(-k * 7.0, b.id * 1.7, k * 2.0)


func _land(node: Node3D, b: Dictionary, at_once: bool) -> void:
	node.rotation = Vector3(0, b.id * 1.7, 0)
	node.position = _ground(b.to)
	node.visible = not b.hit
	if not b.hit:
		node.scale = Vector3(1.3, 0.6, 1.3) * BAG_SIZE
	if at_once:
		return
	var tint: Color = Ui.PLAYER[b.owner]
	var at := node.position
	if b.hit:
		_cart.swallow(tint)
		Look.burst(world, at + Vector3(0, 1.4, 0), [tint, Ui.GOLD] as Array[Color], 40, 4.0, 0.1, false, 0.8)
		# Dva zásahy naráz se nepřekryjí, každý vyskočí na své straně.
		pop(at + Vector3(-1.5 if b.owner == 0 else 1.5, 1.3, 0), "ŽUCH! +%d" % (2 if _view.double else 1), Ui.GOLD if _view.double else tint, 0.8)
		shake(0.45)
		cheer(0.7)
		return
	Look.burst(world, at + Vector3(0, 0.2, 0), [Color("8a6a3a"), Color("d8c45a"), Color("7a9a4a")] as Array[Color], 22, 3.0, 0.1, false, 0.7)
	var near: bool = b.to.distance_to(_view.bin) < Logic.RADIUS * 1.6
	pop(at + Vector3(0, 0.9, 0), "O FOUS!" if near else MISSED[_random.randi() % MISSED.size()], Ui.CREAM, 0.6)


## Ležící pytle kontejner odstrkuje, neprojíždí jimi.
func _push_bags() -> void:
	for id: int in _bags:
		var bag: Dictionary = _bags[id]
		if not bag.landed or not bag.node.visible:
			continue
		var away: Vector3 = bag.node.position - _cart.position
		if away.length() < PUSH:
			bag.node.position = _cart.position + (away.normalized() if away.length() > 0.01 else Vector3.BACK) * PUSH


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	_cart.drive(_ground(_view.bin), delta)
	_push_bags()
	# Před startem a po konci se hráči dívají na nás, při hře do dvora.
	var turn := 0.0 if _view.ready_in > 1.4 or _view.over else PI
	for pawn in pawns:
		pawn.rotation.y = Smooth.angle(pawn.rotation.y, turn, 7.0, delta)
