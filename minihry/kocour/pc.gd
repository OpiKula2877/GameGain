extends SceneScreen
## Tmavý byt shora. Při hře je zhasnuto a myš je vidět, jen když ji prozradí pohled. Kde není, to scéna neví.

const EYE := Vector3(0, 11.6, 8.7)
const AIM := Vector3(0, 0, -0.35)
## Kam si hráči stoupnou na vyhlášení, pod nápis.
const STAGE: Array[Vector2] = [Vector2(-1.35, 2.75), Vector2(1.35, 2.75)]
const RETURN := 0.7

var _view := {}
var _rooms: KocourRooms
var _beam: KocourBeam
var _actors: Array[KocourActor] = []
var _spots: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
## Číslo sýra -> {node, bite}
var _cheeses := {}
var _return := 0.0
## Jak dlouho ještě leží chycená myš.
var _lying := 0.0
var _was_seen := true
var _piled := false


func _build() -> void:
	look(EYE, AIM)
	_rooms = KocourRooms.new()
	world.add_child(_rooms)
	_rooms.light(self)
	_beam = KocourBeam.new()
	world.add_child(_beam)
	for p in 2:
		var figure := actor(p, Vector3.ZERO, 0.0, 1.0)
		world.remove_child(figure)
		var label := text3d(world, Vector3.ZERO, 0.55, Ui.PLAYER[p])
		label.font = load("res://ui/pisma/Bungee-Regular.ttf")
		label.outline_size = 36
		label.outline_modulate = Ui.NIGHT
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		_actors.append(KocourActor.new(p, figure, label))
		world.add_child(_actors[p])
	crowd(KocourRooms.PAWN_WINDOWS, 0.0, 0.92)


func _dark(view: Dictionary) -> bool:
	return view.phase == "hra"


func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	show_rounds(view)
	_dress(view)
	if first:
		_rooms.set_lights(not _dark(view), 0.0)
		_was_seen = view.mouse != null
	if news("round", view.round):
		_return = RETURN
		verdict("")
	_happenings(view)
	_sync_cheeses(view)
	_view = view
	_say(view)
	if view.phase == "konec" or (view.phase == "ukaz" and view.round == view.rounds - 1):
		_finale(view)
	elif view.phase == "ukaz":
		verdict("Výměna rolí", Ui.GOLD)


func _dress(view: Dictionary) -> void:
	for p in 2:
		var mouse: bool = p == view.mouse_player
		if _actors[p].dress("mys" if mouse else "kocour"):
			corner(p, "Myš" if mouse else "Kocour")
			if not _view.is_empty():
				Look.burst(world, _actors[p].pawn.position + Vector3(0, 0.8, 0), [Ui.PLAYER[p], Color.WHITE] as Array[Color], 40, 3.4, 0.13, false, 0.8)


func _say(view: Dictionary) -> void:
	if view.phase == "pripravit":
		note("Myš se v tmě ztratí. Najde ji světlo, hluk a drobky.")
	elif view.phase == "hra" and view.round == 1 and view.left < 10.0:
		var gap: int = view.scores[view.mouse_player] - view.scores[1 - view.mouse_player]
		note("Myš vede." if gap > 0 else ("Je to nerozhodně." if gap == 0 else "Myši chybí ještě %d." % -gap), Ui.GOLD)
	else:
		note("")


func _happenings(view: Dictionary) -> void:
	var cat := _actors[1 - view.mouse_player]
	var mouse := _actors[view.mouse_player]
	if news("pounces", view.pounces):
		cat.pawn.squash(0.4)
		Look.burst(world, cat.pawn.position + Vector3(0, 0.15, 0), [Color("cfc6dd"), Color.WHITE] as Array[Color], 14, 2.2, 0.1, false, 0.5)
	if news("noises", view.noises):
		_ripple(view.noise_at)
	if news("eaten", view.eaten):
		var at := _at(view.eaten_at, 0.4)
		pop(at + Vector3(0, 0.7, 0), "+1", Ui.PLAYER[view.mouse_player], 0.7)
		Look.burst(world, at, [Color("ffc62e"), Color("ffe58a")] as Array[Color], 34, 3.4, 0.11, true, 0.8)
	if news("caught", view.caught):
		var at := _at(view.caught_at, 0.7)
		pop(Vector3(clampf(at.x, -5.0, 5.0), 1.9, maxf(at.z, -2.2)), ["CHRAMST!", "MÁM TĚ!", "MŇAU!"].pick_random(), Ui.PLAYER[1 - view.mouse_player], 0.95)
		Look.burst(world, at, [Color.WHITE, Ui.PLAYER[view.mouse_player], Color("ffd35e")] as Array[Color], 70, 5.2, 0.13, true, 1.0)
		shake(0.8)
		cheer(1.2)
		cat.pawn.reach("nahoru", 0.1)
		mouse.pawn.fall()
		_lying = 1.0
		_spots[view.mouse_player] = view.caught_at


## Kruh z hluku. Ukáže místo, ne směr.
func _ripple(at: Vector2) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.42
	torus.outer_radius = 0.5
	var ring := Shapes.add(world, torus, Color("fff1cf"), _at(at, 0.12), Vector3.ZERO, 1.4)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ring.material_override as StandardMaterial3D
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.scale = Vector3(0.3, 0.2, 0.3)
	var t := create_tween().set_parallel()
	t.tween_property(ring, "scale", Vector3(2.0, 0.2, 2.0), 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(material, "albedo_color:a", 0.0, 0.8)
	t.tween_property(material, "emission_energy_multiplier", 0.0, 0.8)
	t.chain().tween_callback(ring.queue_free)
	if _view.is_empty() or _view.mouse == null:
		pop(_at(at, 0.5), "ťap", Ui.CREAM, 0.36)


func _sync_cheeses(view: Dictionary) -> void:
	var alive := {}
	for c: Dictionary in view.cheeses:
		alive[c.id] = true
		if not _cheeses.has(c.id):
			var node := Look.add(world, "kocour_syr", _at(c.pos, 0.02), c.id * 1.7, 0.95)
			var glow := OmniLight3D.new()
			glow.position.y = 0.6
			glow.light_color = Color("ffc83c")
			glow.light_energy = 0.9
			glow.omni_range = 1.3
			node.add_child(glow)
			_cheeses[c.id] = {node = node, bite = c.bite, age = 0.0}
		var one: Dictionary = _cheeses[c.id]
		if c.bite > one.bite + 0.12:
			one.bite = c.bite
			Look.burst(world, _at(c.pos, 0.35), [Color("ffc62e"), Color("ffe58a")] as Array[Color], 7, 1.9, 0.09, true, 0.5)
		one.shake = c.bite > 0.0 and c.bite != one.get("last", c.bite)
		one.last = c.bite
	for id: int in _cheeses.keys():
		if not alive.has(id):
			_cheeses[id].node.queue_free()
			_cheeses.erase(id)


func _at(spot_2d: Vector2, height := 0.0) -> Vector3:
	return Vector3(spot_2d.x, height, spot_2d.y)


func _finale(view: Dictionary) -> void:
	var winner := -1 if view.scores[0] == view.scores[1] else int(view.scores[1] > view.scores[0])
	if _outcome.is_empty():
		travel(Vector3(0, 6.0, 9.6), Vector3(0, 1.0, 1.4), 0.9)
	if not _piled:
		_piled = true
		for id: int in _cheeses:
			_cheeses[id].node.visible = false
		for p in 2:
			_pile(p, view.scores[p])
	present({winner = winner})


## Co kdo ukradl, leží na hromádce vedle něj.
func _pile(p: int, count: int) -> void:
	var side := -1.0 if p == 0 else 1.0
	for i in mini(count, 9):
		var node := Look.add(world, "kocour_syr", Vector3(side * (2.15 + 0.12 * (i % 3) * side * side), 0.33 * i, STAGE[p].y - 0.1), i * 2.1, 0.92)
		node.scale = Vector3.ONE * 0.01
		var t := create_tween()
		t.tween_interval(0.5 + 0.09 * i)
		t.tween_property(node, "scale", Vector3.ONE * 0.92, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	_return = maxf(0.0, _return - delta)
	_lying = maxf(0.0, _lying - delta)
	_rooms.set_lights(not _dark(_view), delta)
	var over: bool = _view.phase == "konec" or (_view.phase == "ukaz" and _view.round == _view.rounds - 1)
	var labels: bool = _view.phase == "pripravit"
	for p in 2:
		var is_mouse: bool = p == _view.mouse_player
		var body: Variant = _view.mouse if is_mouse else _view.cat
		_move(p, body, is_mouse, over, delta)
		var here: bool = body != null or over or (is_mouse and _lying > 0.0)
		_actors[p].show_up(here, ("MYŠ" if is_mouse else "KOCOUR") if labels else "", delta)
	_stare(delta)
	var cat := _actors[1 - _view.mouse_player]
	_beam.shine(_dark(_view), _view.cat.pos, _view.cat.facing, cat.eyes(), delta)
	for id: int in _cheeses:
		var one: Dictionary = _cheeses[id]
		one.age += delta
		var grown: float = minf(one.age * 4.0, 1.0) * (0.95 - 0.4 * one.last)
		one.node.scale = Vector3.ONE * maxf(grown, 0.05)
		one.node.rotation.z = sin(_age * 38.0) * 0.16 if one.shake else 0.0


func _move(p: int, body: Variant, is_mouse: bool, over: bool, delta: float) -> void:
	var actor_node := _actors[p]
	if over:
		if actor_node.pawn.down:
			actor_node.pawn.rise()
		var before := _spots[p]
		_spots[p] = before.lerp(STAGE[p], 1.0 - exp(-delta * 3.5))
		var speed := before.distance_to(_spots[p]) / maxf(delta, 0.001)
		actor_node.place(_spots[p], Vector2.DOWN if speed < 1.0 else _spots[p] - before, speed, false, delta)
		return
	if is_mouse and _lying > 0.0:
		return
	if body == null:
		_was_seen = false
		return
	if actor_node.pawn.down:
		actor_node.pawn.rise()
	if is_mouse and not _was_seen:
		_was_seen = true
		_spots[p] = body.pos
		actor_node.pawn.rotation.y = atan2(body.facing.x, body.facing.y)
		if _view.phase == "hra":
			pop(_at(body.pos, 1.7), "!", Ui.ROSE, 0.9)
	var leaping: bool = not is_mouse and body.pounce
	_spots[p] = _spots[p].lerp(body.pos, 1.0 - exp(-delta * 8.0)) if _return > 0.0 else body.pos
	actor_node.place(_spots[p], body.facing, body.speed, leaping, delta)
	if leaping or (is_mouse and body.run):
		actor_node.pawn.reach("vpred", 0.08)
	elif _lying <= 0.0:
		actor_node.pawn.reach("klid", 0.2)


## Sousedi v oknech koukají za kocourem.
func _stare(delta: float) -> void:
	for f in fans:
		var to: Vector3 = _at(_view.cat.pos) - f.position
		f.rotation.y = Smooth.angle(f.rotation.y, clampf(atan2(to.x, to.z), -0.8, 0.8), 4.0, delta)
