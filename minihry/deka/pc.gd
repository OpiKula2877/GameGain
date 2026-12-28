extends SceneScreen
## Dvůr pod panelákem. Sousedi házejí z oken věci, dvojice běhá s dekou a zachráněné končí v kontejneru.

const FRONT := -3.2
const FLOOR_AT: Array[float] = [3.0, 4.95, 6.9]
const SKIP_AT := Vector3(7.45, 0, -0.9)
const SIZES := {"deka_televize": 1.0, "deka_klavir": 0.95, "deka_kvetinac": 1.05, "pracka": 0.95, "trpaslik": 1.15,
		"kachna": 1.0, "zachod_misa": 0.95, "gauc": 0.62}

var _blanket: Blanket
## id věci -> {node, shadow, window, state}
var _things := {}
var _neighbours: Array[Pawn] = []
var _glows := {}
var _saved := 0
var _wrecks := 0
var _spots: Array[float] = [-1.4, 1.4]
var _built := false
## Po konci deka leží na zemi a ruce mají volno.
var _ended := false


func _build() -> void:
	look(Vector3(0.4, 4.1, 12.6), Vector3(0.4, 3.75, 0))
	Look.add_night(world, 0.01)
	Look.plate(world, "beton", Vector2(90, 60), 0.5, Color(0.6, 0.56, 0.62))
	Look.add(world, "deka_fasada", Vector3(0, 0, FRONT))
	_surroundings()
	for p in 2:
		actor(p, Vector3(_spots[p], 0, 0), PI / 2.0 if p == 0 else -PI / 2.0, 1.35)
	_blanket = Blanket.new()
	world.add_child(_blanket)
	for id in spectators():
		var n := Pawn.new(id, 0)
		n.ring.visible = false
		n.visible = false
		n.scale = Vector3.ONE * 1.15
		world.add_child(n)
		_neighbours.append(n)


func _surroundings() -> void:
	for spec: Array in [["panelak", -13.5, -13.0, 2.9, 0.35], ["panelak", 14.0, -13.0, 2.9, -0.35], ["strom", -8.6, -1.6, 2.0, 0.0],
			["strom", 10.8, -4.0, 2.4, 1.0], ["ker", -7.6, -2.5, 1.3, 0.0], ["ker", -5.4, -2.8, 0.9, 1.0], ["ker", 4.6, -2.8, 0.9, 2.0],
			["lucerna", -7.6, 0.9, 2.1, 0.0]]:
		Look.add(world, spec[0], Vector3(spec[1], 0, spec[2]), spec[4], spec[3])
	Look.add(world, "deka_kontejner", SKIP_AT, -0.25, 0.95)
	lamp(Vector3(-6.9, 2.3, 1.3), Color("ffb060"), 2.6, 6.5)
	lamp(Vector3(0, 1.5, FRONT + 1.0), Color("ffc070"), 1.6, 4.0)
	spot(Vector3(2.0, 11.0, 9.0), Vector3(0, 1.5, -1.0), Color("ffe6c4"), 9.0, 42.0)
	spot(Vector3(9.5, 6.0, 5.0), SKIP_AT, Color("ffd9a0"), 5.0, 22.0)


func _update(view: Dictionary) -> void:
	for p in 2:
		_spots[p] = view.players[p]
	if not _built:
		_restore(view)
	countdown(view.ready_in, "CHYTAT!")
	title("Zachráněno %d z %d" % [view.saved.size(), view.need], Ui.CREAM)
	note("" if view.phase != "hra" or view.taut else "Napněte deku!", Ui.ROSE)
	var here := {}
	for t: Dictionary in view.things:
		here[t.id] = true
		_show_thing(t)
	for id: int in _things.keys():
		if not here.has(id):
			_put_away(_things[id])
			_things.erase(id)
	if view.phase == "konec":
		_drop_blanket()
		var good: bool = view.saved.size() >= view.need
		present({success = good}, "Sousedi děkují. Neděkují." if good else "Zametat bude kdo?")


func _drop_blanket() -> void:
	if not _ended:
		_ended = true
		create_tween().tween_property(_blanket, "lift", 0.0, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## Po výpadku: co už leží v kontejneru a na zemi, tam prostě je.
func _restore(view: Dictionary) -> void:
	_built = true
	for p in 2:
		pawns[p].position.x = _spots[p]
	var falling := {"chyceno": 0, "rozbito": 0}
	for t: Dictionary in view.things:
		if falling.has(t.state):
			falling[t.state] += 1
	for i in view.saved.size() - falling.chyceno:
		_in_skip(_model(view.saved[i]), false)
	for i in view.wrecks.size() - falling.rozbito:
		_wreck(_model(view.wrecks[i][0]), view.wrecks[i][1], false)


func _model(kind: String) -> Node3D:
	return Look.add(world, kind, Vector3.ZERO, 0.0, SIZES.get(kind, 1.0))


# --- Věci ve vzduchu ---

func _show_thing(t: Dictionary) -> void:
	if not _things.has(t.id):
		_things[t.id] = {node = _model(t.kind), shadow = _marker(t.x), state = "", spin = 1.0 if t.id % 2 else -1.0, x = t.x, kind = t.kind,
				who = _neighbours[t.id % _neighbours.size()], window = Vector3(t.x, FLOOR_AT[t.level], FRONT)}
	var thing: Dictionary = _things[t.id]
	if thing.state != t.state:
		var first: bool = thing.state == ""
		thing.state = t.state
		_changed(thing, first)
	var node: Node3D = thing.node
	match t.state:
		"okno":
			node.position = thing.window + Vector3(sin(_age * 30.0) * 0.03, -0.55 + absf(sin(_age * 9.0)) * 0.12, 0.0)
		"pada":
			var out := smoothstep(0.0, 0.45, t.fall)
			var top: float = thing.window.y - 0.4
			node.position = Vector3(t.x, lerpf(top, Blanket.HEIGHT - 0.1, t.fall * t.fall) + sin(minf(t.fall / 0.45, 1.0) * PI) * 0.35, lerpf(FRONT, 0.0, out))
			node.rotation = Vector3(t.fall * 0.9, 0, 0.7 * thing.spin * sin(t.fall * 5.0))
		"chyceno":
			node.position.y = Smooth.num(node.position.y, _blanket.height_at(t.x), 24.0, get_process_delta_time())
			node.rotation = Smooth.vec(node.rotation, Vector3.ZERO, 9.0, get_process_delta_time())
	var size := lerpf(0.35, 1.0, t.fall)
	thing.shadow.scale = Vector3(size, 1.0, size)


func _changed(thing: Dictionary, first: bool) -> void:
	var who: Pawn = thing.who
	match thing.state:
		"okno":
			who.visible = true
			who.position = thing.window + Vector3(0, -0.98, -0.62)
			who.reach("nahoru")
			who.hop()
			_glow(thing.window, true)
		"pada":
			who.reach("vpred", 0.1)
			_glow(thing.window, true)
		"chyceno":
			_land(thing)
			if not first:
				_blanket.hit(thing.x)
				pop(Vector3(thing.x, 2.3, 0.4), "MÁME!", Ui.LEAF, 0.5)
				for p in pawns:
					p.squash(0.6)
		"rozbito":
			_land(thing)
			_wreck(thing.node, thing.x, not first)
			thing.node = null


func _land(thing: Dictionary) -> void:
	thing.shadow.visible = false
	thing.who.visible = false
	_glow(thing.window, false)


func _put_away(thing: Dictionary) -> void:
	_land(thing)
	thing.shadow.queue_free()
	if thing.node and thing.state == "chyceno":
		_in_skip(thing.node, true)
	elif thing.node:
		thing.node.queue_free()


## Kruh na zemi ukazuje, kam to spadne.
func _marker(x: float) -> Node3D:
	var ring := MeshInstance3D.new()
	var shape := TorusMesh.new()
	shape.inner_radius = 0.62
	shape.outer_radius = 0.76
	ring.mesh = shape
	ring.material_override = Shapes.material(Ui.GOLD, 1.6)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = Vector3(x, 0.03, 0.0)
	world.add_child(ring)
	return ring


func _glow(window: Vector3, on: bool) -> void:
	if not _glows.has(window):
		var pane := Shapes.add(world, Shapes.box(Vector3(1.16, 1.36, 0.04)), Color("ffc65a"), window + Vector3(0, 0, -0.96), Vector3.ZERO, 0.6)
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var light := OmniLight3D.new()
		light.light_color = Color("ffc060")
		light.light_energy = 0.8
		light.omni_range = 2.4
		light.position = Vector3(0, 0.3, 0.75)
		pane.add_child(light)
		_glows[window] = pane
	_glows[window].visible = on


# --- Kam věci skončí ---

func _in_skip(node: Node3D, animated: bool) -> void:
	var i := _saved
	_saved += 1
	var row := 0 if i < 3 else (1 if i < 6 else 2)
	var column: int = i % 3
	var at := SKIP_AT + Vector3((column - 1) * 0.92 + row * 0.12, 0.42 + row * 0.62, 0.12 * (1 - column % 2))
	var turn := Vector3(0, -0.25 + sin(i * 2.3) * 0.4, sin(i * 1.7) * 0.28)
	var small := node.scale * 0.8
	if not animated:
		node.position = at
		node.rotation = turn
		node.scale = small
		return
	var from := node.position
	var t := create_tween()
	t.tween_method(func(k: float) -> void: node.position = from.lerp(at, k) + Vector3.UP * sin(k * PI) * 2.6, 0.0, 1.0, 0.6)
	t.parallel().tween_property(node, "rotation", turn, 0.6)
	t.parallel().tween_property(node, "scale", small, 0.6)
	t.tween_callback(func() -> void: Look.burst(world, at + Vector3.UP * 0.4, [Color("ffe6b0"), Color("d8c8a8")] as Array[Color], 10, 1.6))


## Rozbitá věc zůstane zaražená v betonu i se střepy.
func _wreck(node: Node3D, x: float, animated: bool) -> void:
	var i := _wrecks
	_wrecks += 1
	node.position = Vector3(x, -0.16, -0.75 - 0.35 * (i % 3))
	node.rotation = Vector3(-0.35, sin(i * 2.0) * 0.8, 0.55 if i % 2 else -0.6)
	node.scale *= 0.85
	for k in 7:
		var way := Vector2.from_angle(k * 0.9 + i) * (0.55 + 0.12 * (k % 3))
		Shapes.add(world, Shapes.box(Vector3(0.2, 0.06, 0.13)), Color("57505e").lightened(0.1 * (k % 3)),
				Vector3(x + way.x, 0.03, node.position.z + way.y * 0.6), Vector3(0.2 * (k % 2), k, 0.3))
	if animated:
		Look.burst(world, Vector3(x, 0.3, -0.4), [Color("d8d2e0"), Color("8c8496"), Color("ffcf70")] as Array[Color], 40, 4.5)
		pop(Vector3(x, 1.5, 0.4), ["KŘACH!", "PRÁSK!", "ŘACH!", "A JE PO TOM"][i % 4], Ui.ROSE, 0.6)
		shake(0.9)
		for p in pawns:
			p.squash(0.4)


# --- Dvojice s dekou ---

func _process(delta: float) -> void:
	super(delta)
	if not _built:
		return
	for p in 2:
		var pawn := pawns[p]
		var before := pawn.position.x
		pawn.position.x = Smooth.num(before, _spots[p], 22.0, delta)
		pawn.stride(absf(pawn.position.x - before) / maxf(delta, 0.001) / 1.35, delta)
	if _ended:
		return
	for pawn in pawns:
		pawn.reach("vpred")
	# Ruce drží deku kousek před tělem.
	_blanket.stretch(pawns[0].position.x + Blanket.Logic.ARM, pawns[1].position.x - Blanket.Logic.ARM)

