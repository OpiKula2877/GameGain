extends SceneScreen
## Noční byt při svíčce. Kamera jde s chodcem a dál než ke kraji světla nedohlédne nikdo.
## V rohu jsou vidět máminy dveře. Po konci se rozsvítí a je vidět, kudy se vlastně chodilo.

const EYE := Vector3(0, 6.5, 4.1)
## Figurky mají vlastní světlo, svíčka přímo nad hlavou by je přepálila.
const PEOPLE := 2
const SIZE := 1.25
const SOUNDS := {"zed": "BUM!", "kachna": "KVÍÍÍK!", "auticko": "TÚ TÚÚ!", "kostky": "AU AU AU!", "backory": "ŽUCH!", "kocour": "MŇAAAU!",
		"kaktus": "AUUU!", "susak": "ŘACH!", "linka": "CINK!", "vana": "BONG!", "pracka": "DUNG!"}
const ENDS := {"zachod": "Úleva!", "mama": "Máma je vzhůru!", "pozde": "Pozdě. Vezmi hadr."}

var _stage: ZachodStage
var _mum: ZachodMum
var _env: Environment
var _candle: OmniLight3D
var _soft: OmniLight3D
var _face: OmniLight3D
var _wick: Node3D
var _ceiling: OmniLight3D
var _cat: Node3D
var _view := {}
var _at := Vector2.ZERO
var _light := 0.0
var _finished := false


func _build() -> void:
	Look.add_indoor(world, Color("ffe6cc"), 0.0)
	_env = (world.get_child(-1) as WorldEnvironment).environment
	_env.background_color = Color("06040e")
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_stage = ZachodStage.new()
	world.add_child(_stage)
	for p in 2:
		_own_light(actor(p, Vector3.ZERO, 0.0, SIZE))
	_candle = lamp(Vector3.ZERO, Color("ffcb8c"), 3.4, 3.2)
	_candle.omni_attenuation = 0.55
	_candle.shadow_enabled = true
	_candle.shadow_blur = 1.8
	_candle.light_cull_mask = 1
	# Slabé světlo bez stínů, aby v kruhu nic neutonulo v černé.
	_soft = lamp(Vector3.ZERO, Color("ff9a5a"), 0.9, 3.2)
	_soft.omni_attenuation = 0.55
	_soft.light_cull_mask = 1
	_face = lamp(Vector3.ZERO, Color("ffd9a6"), 2.2, 6.0)
	_face.light_cull_mask = PEOPLE
	_ceiling = lamp(Vector3.ZERO, Color("fff0d8"), 0.0, 22.0)
	_ceiling.omni_attenuation = 0.5
	_cat = Look.add(world, "kocka", Vector3.ZERO, 0.0, 1.25)
	_wick = _own_light(Look.add(world, "zachod_svicka"))
	_mum = ZachodMum.new()
	add_child(_mum)


func _own_light(node: Node3D) -> Node3D:
	for part: VisualInstance3D in Look.shadowless(node).find_children("*", "VisualInstance3D", true, false):
		part.layers = PEOPLE
	return node


func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	_view = view
	if first:
		_open_scene(view)
	countdown(view.ready_in, "POTICHU!")
	title("Cesta na záchod")
	clock(view.left if view.phase == "hra" else -1.0, view.total)
	corner(view.walker, "jde potmě")
	corner(1 - view.walker, "má plán bytu")
	_stage.show_view(view)
	if news("bumps", view.bumps):
		_thud(view.bump)
		_mum.wake(view.bumps)
	_say(view)
	if view.phase == "konec" and not _finished:
		_finished = true
		_finale(view, first)


func _open_scene(view: Dictionary) -> void:
	_at = view.pos
	_mum.wake(view.bumps, true)
	var walker := pawns[view.walker]
	pawns[1 - view.walker].visible = false
	walker.position = _spot(_at)
	walker.rotation.y = atan2(view.heading.x, view.heading.y)
	walker.reach("vpred", 0.01)
	_wick.scale = Vector3.ONE * 1.1
	_wick.position = _hand(walker)
	_aim()


func _say(view: Dictionary) -> void:
	if view.phase == "pripravit":
		note("%s čte plán z telefonu a radí. Mluvte. Potichu." % _names[1 - view.walker])
	elif view.phase == "konec":
		note("Co to má být?!" if view.why == "mama" else "", Ui.ROSE)
	else:
		note(["Hračky na plánu nejsou.", "Máma se obrátila. Zbývají dvě rány.", "Máma poslouchá. Další rána je poslední."][mini(view.bumps, 2)],
				[Ui.CREAM, Ui.GOLD, Ui.ROSE][mini(view.bumps, 2)])


func _thud(bump: Dictionary) -> void:
	shake(0.7)
	pawns[_view.walker].squash(0.7)
	var at := _spot(bump.at) + Vector3(0, 1.0, 0)
	# Poslední ránu už překryje pruh s výsledkem.
	if _view.phase != "konec":
		pop(at + Vector3(0, 0.9, 0), SOUNDS.get(bump.kind, "PRÁSK!"), Ui.ROSE, 0.62)
	Look.burst(world, at, [Color("ffe2a8"), Color("ff9d5c")] as Array[Color], 26, 3.0, 0.1, true, 0.6)
	if bump.kind in ZachodBuilder.TOYS:
		_kick(_stage.take_toy(bump.kind, bump.at), _spot(bump.at))
	elif bump.kind == "kocour":
		_kick(Look.add(world, "kocka", _spot(bump.at), 0.0, 1.25), _spot(bump.at))


## Odlétne obloukem do tmy.
func _kick(thing: Node3D, from: Vector3) -> void:
	var way := (from - pawns[_view.walker].position) * Vector3(1, 0, 1)
	way = way.normalized() if way.length() > 0.05 else Vector3.RIGHT
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		thing.position = from + way * 2.6 * k + Vector3(0, sin(k * PI) * 1.1, 0)
		thing.rotation = Vector3(k * 7.0, k * 5.0, 0), 0.0, 1.0, 0.65)
	t.tween_callback(thing.queue_free)


func _spot(at: Vector2) -> Vector3:
	return Vector3(at.x, 0, at.y)


func _hand(walker: Pawn) -> Vector3:
	return walker.position + Vector3(0.0, 0.6, 0.47).rotated(Vector3.UP, walker.rotation.y) * SIZE


func _aim() -> void:
	var middle := _spot(_at)
	look(middle + EYE, middle + Vector3(0, 0.3, -0.4))


func _process(delta: float) -> void:
	# Kamera se míří před základem, ten k ní přidá otřesy.
	if not _view.is_empty() and _view.phase != "konec":
		_at = _view.pos
		_aim()
	super(delta)
	if _view.is_empty():
		return
	var over: bool = _view.phase == "konec"
	_light = Smooth.num(_light, float(over), 5.0, delta)
	_env.ambient_light_energy = 0.5 * _light
	_ceiling.light_energy = 1.4 * _light
	_ceiling.position = _spot(_at) + Vector3(-1.5, 6.0, 3.0)
	var walker := pawns[_view.walker]
	if not over:
		walker.position = _spot(_at)
		walker.face(_view.heading, delta, 14.0)
		walker.stride(_view.speed, delta)
		walker.reach("vpred")
		_wick.position = _hand(walker)
	else:
		walker.stride(0.0, delta)
	# Plamen se chvěje, okraj světla ale drží, aby neukazoval víc, než PC ví.
	_candle.position = walker.position + Vector3(0, 2.2, 0)
	_soft.position = _candle.position
	_face.position = walker.position + Vector3(-0.8, 2.6, 2.6)
	var flame := (1.0 + sin(_age * 11.0) * 0.05 + sin(_age * 17.3) * 0.04) * (1.0 - _light)
	_candle.light_energy = 3.4 * flame
	_soft.light_energy = 0.9 * flame
	_face.light_energy = lerpf(2.2 * flame, 0.7, _light)
	_move_cat(delta)


func _move_cat(delta: float) -> void:
	var cat: Variant = _view.cat
	var was := _cat.visible
	_cat.visible = cat != null
	if cat == null:
		return
	var goal := _spot(cat.pos)
	var turn := atan2(cat.facing.x, cat.facing.y)
	_cat.position = goal + Vector3(0, absf(sin(_age * 9.0)) * 0.07 if cat.walking else 0.0, 0)
	_cat.rotation.y = turn if not was else Smooth.angle(_cat.rotation.y, turn, 8.0, delta)


# --- Konec ---

func _finale(view: Dictionary, at_once: bool) -> void:
	_mum.wake(3 if view.why == "mama" else view.bumps, at_once)
	_mum.visible = false
	_wick.visible = false
	var taken: Array[Vector2] = [view.pos]
	var walker := pawns[view.walker]
	walker.position = _spot(view.pos)
	walker.rotation.y = 0.0
	walker.reach("klid")
	# Kdo radil, přiběhne se podívat.
	var guide := pawns[1 - view.walker]
	taken.append(_free_beside(view, taken))
	guide.position = _spot(taken[1])
	guide.visible = true
	guide.hop()
	var middle := (_spot(taken[0]) + _spot(taken[1])) / 2.0
	if view.why == "mama":
		var place := _free_beside(view, taken)
		var mum := Look.add(world, "zachod_mama", _spot(place), 0.0, 1.45)
		_own_light(mum)
		mum.rotation.y = clampf(atan2(view.pos.x - place.x, view.pos.y - place.y), -0.7, 0.7)
		_stomp(mum)
		shake(0.9)
		middle = (middle * 2.0 + _spot(place)) / 3.0
	elif view.why == "pozde":
		_puddle(_spot(view.pos))
	else:
		_splash(view)
	travel(middle + Vector3(0, 6.3, 5.0), middle + Vector3(0, 1.15, 0), 0.05 if at_once else 0.9)
	present({success = view.why == "zachod"}, ENDS[view.why])


func _stomp(mum: Node3D) -> void:
	var t := mum.create_tween().set_loops()
	t.tween_property(mum, "position:y", 0.16, 0.1)
	t.parallel().tween_property(mum, "rotation:z", 0.09, 0.1)
	t.tween_property(mum, "position:y", 0.0, 0.1)
	t.parallel().tween_property(mum, "rotation:z", -0.09, 0.1)


func _puddle(at: Vector3) -> void:
	var pool := Shapes.add(world, Shapes.cone(0.75, 0.75, 0.02), Color("ffe04a"), at + Vector3(0, 0.015, 0.1))
	(pool.material_override as StandardMaterial3D).roughness = 0.08
	pool.scale = Vector3(0.05, 1, 0.05)
	create_tween().tween_property(pool, "scale", Vector3.ONE, 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _splash(view: Dictionary) -> void:
	var seat: Rect2 = view.plan.items[0].rect
	Look.burst(world, _spot(seat.get_center()) + Vector3(0, 0.7, 0), [Color("8fdcff"), Color.WHITE] as Array[Color], 60, 4.2, 0.1, false, 1.0)


## Volné místo vedle chodce, kde nikdo a nic nestojí. Nejradši po stranách, ať nikdo nikoho nezakrývá.
func _free_beside(view: Dictionary, taken: Array[Vector2]) -> Vector2:
	var best: Vector2 = view.pos + Vector2(0.95, 0)
	var least := INF
	for i in 24:
		for far: float in [0.95, 1.3, 1.7, 2.2]:
			var at: Vector2 = view.pos + Vector2.from_angle(i * TAU / 24.0) * far
			var cost := far + absf(sin(i * TAU / 24.0)) * 0.9
			if cost >= least or taken.any(func(t: Vector2) -> bool: return t.distance_to(at) < 0.9):
				continue
			if _blocked(view.plan, view.pos, at):
				continue
			least = cost
			best = at
	return best


## Stojí tam něco, nebo je to za zdí?
func _blocked(plan: Dictionary, from: Vector2, at: Vector2) -> bool:
	for i: Dictionary in plan.items:
		if ZachodFlat.gap(i.rect, at) < 0.36:
			return true
	for w: Rect2 in plan.walls:
		for k in 5:
			if ZachodFlat.gap(w, from.lerp(at, (k + 1) / 5.0)) < (0.36 if k == 4 else 0.05):
				return true
	return false
