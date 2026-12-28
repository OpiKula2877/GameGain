extends SceneScreen
## Dvě ulice podél potoka plné neonů. Oba jezdci jsou vidět zezadu, na konci se otočí k divákovi.

const Logic := preload("res://minihry/kolobezky/logic.gd")

const EYE := Vector3(0, 4.7, 7.6)
const AIM := Vector3(0, 0.55, -5.6)
const STREET_X := 3.05
const SIZE := 1.1
## Kde na koloběžce figurka stojí.
const DECK := Vector3(0, 0.19, 0.1)
const BANGS := {popelnice = "KŘACH!", pes = "HAF!", kanal = "ŽBLUŇK!"}

var _streets: Array[KolobezkyStreet] = []
## Koloběžka i s jezdcem.
var _riders: Array[Node3D] = []
var _scooters: Array[Node3D] = []
var _flames: Array[GPUParticles3D] = []
var _gap: GapBar
var _view := {}
var _filming := false
var _water: StandardMaterial3D


func _build() -> void:
	look(EYE, AIM)
	_night()
	_stream()
	for p in 2:
		var street := KolobezkyStreet.new(p)
		street.position.x = STREET_X * street.side
		world.add_child(street)
		_streets.append(street)
		_riders.append(_rider(p, street))
	hud.sign(_names, "Koloběžky")
	_gap = GapBar.new(560.0)
	hud.add_child(_gap)
	_gap.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_gap.offset_left = -280
	_gap.offset_right = 280
	_gap.offset_top = -78
	_gap.offset_bottom = -20


func _rider(p: int, street: KolobezkyStreet) -> Node3D:
	var rider := Node3D.new()
	street.add_child(rider)
	var scooter := Look.add(rider, "kolobezky_kolobezka", Vector3.ZERO, PI, 1.15)
	Look.paint(scooter, Ui.PLAYER[p], 0.35)
	_scooters.append(scooter)
	var pawn := actor(p, DECK, PI, SIZE, rider)
	pawn.ring.visible = false
	pawn.reach("vpred", 0.01)
	var light := SpotLight3D.new()
	light.position = Vector3(0, 0.75, -0.5)
	light.rotation.x = -0.16
	light.light_color = Color("ffeec0")
	light.light_energy = 5.0
	light.spot_range = 13.0
	light.spot_angle = 24.0
	rider.add_child(light)
	# Aby jezdec nesplýval s asfaltem.
	var rim := OmniLight3D.new()
	rim.position = Vector3(0, 1.9, 1.5)
	rim.light_color = Ui.PLAYER[p].lightened(0.55)
	rim.light_energy = 1.7
	rim.omni_range = 3.4
	rider.add_child(rim)
	var flame := Look.smoke(0.34, 34, 0.45, Color(0.35, 1.0, 0.45, 0.85))
	(flame.process_material as ParticleProcessMaterial).direction = Vector3(0, 0.12, 1)
	(flame.process_material as ParticleProcessMaterial).initial_velocity_min = 2.6
	(flame.process_material as ParticleProcessMaterial).initial_velocity_max = 4.2
	flame.position = Vector3(0, 0.22, 0.72)
	flame.emitting = false
	flame.preprocess = 0.0
	rider.add_child(flame)
	_flames.append(flame)
	return rider


## Fialová noc, ve které svítí hlavně neony. Mlha schová konec ulice.
func _night() -> void:
	Look.add_night(world, 0.016)
	for node in world.get_children():
		if node is WorldEnvironment:
			var env: Environment = node.environment
			env.ambient_light_color = Color("7f6fe0")
			env.ambient_light_energy = 0.62
			env.fog_light_color = Color("6a2a78")
			env.ssr_enabled = true
			env.ssr_max_steps = 48
			env.glow_intensity = 0.9
		elif node is DirectionalLight3D and node.shadow_enabled:
			node.light_color = Color("9f8cff")
			node.light_energy = 0.8


## Mezi ulicemi teče potok, na kterém se lesknou světla.
func _stream() -> void:
	var water := Shapes.add(world, Shapes.box(Vector3(2.4, 0.1, 110)), Color("1b5a78"), Vector3(0, -0.12, -50))
	var paint: StandardMaterial3D = water.material_override
	paint.metallic = 0.25
	paint.roughness = 0.12
	paint.normal_enabled = true
	paint.normal_texture = Look.texture("skala", "normal")
	paint.normal_scale = 1.4
	paint.uv1_triplanar = true
	paint.uv1_scale = Vector3(0.7, 0.7, 0.25)
	paint.emission_enabled = true
	paint.emission = Color("0a2c50")
	_water = paint


func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	_view = view
	countdown(view.ready_in, "JEĎ!")
	clock(-1.0 if view.over or view.ready_in > 0.0 else view.left, Logic.SECONDS)
	_gap.show_gap(view.pos)
	_gap.visible = view.ready_in <= 0.0
	note("Psa i kanál jde přeskočit. Popelnici ne." if view.ready_in > 0.0 else "")
	for p in 2:
		corner(p, "%d m" % int(view.pos[p]))
		if news("falls%d" % p, view.falls[p]):
			_crash(p, view.hit[p])
		elif view.crash[p] <= 0.0 and pawns[p].down:
			pawns[p].rise()
		elif first and view.crash[p] > 0.0:
			pawns[p].fall()
		if news("cans%d" % p, view.cans[p]):
			_drink(p)
	if view.over:
		_finish(first)


func _spot(p: int, height: float) -> Vector3:
	return _streets[p].position + _riders[p].position + Vector3(0, height, 0)


## Nápis nad jezdcem, který nevyteče z obrazovky.
func _above(p: int) -> Vector3:
	var at := _spot(p, 1.8)
	return Vector3(clampf(at.x, -3.6, 3.6), at.y, at.z)


func _crash(p: int, kind: String) -> void:
	pawns[p].fall()
	_streets[p].smash(_view)
	pop(_above(p), BANGS.get(kind, "AU!"), Ui.PLAYER[p], 0.6)
	var dust: Array[Color] = [Color("8dff5e"), Color("2f6b2a"), Color("d8ffc0")]
	if kind != "kanal":
		dust = [Color("fff0a0"), Color("ff7ab0"), Color("5a4a80")]
	Look.burst(world, _spot(p, 0.6), dust, 46, 4.6, 0.12, false, 0.9)
	shake(0.55)


func _drink(p: int) -> void:
	pop(_above(p), "TURBO!", Color("8dff5e"), 0.5)
	Look.burst(world, _spot(p, 0.8), [Color("8dff5e"), Color("fff27a"), Color.WHITE] as Array[Color], 30, 4.0, 0.1, true, 0.7)


func _finish(at_once: bool) -> void:
	var gap: float = _view.pos[0] - _view.pos[1]
	var winner := -1 if absf(gap) < Logic.EVEN else int(gap < 0.0)
	if not _filming:
		_filming = true
		# Dopadl vítěz zrovna na zem? Slaví se vestoje.
		for p in 2:
			pawns[p].rise()
		var x: float = _spot(winner, 0.0).x * 0.8 if winner >= 0 else 0.0
		travel(Vector3(x, 2.7, 6.6), Vector3(x, 1.55, -1.0), 0.01 if at_once else 1.0)
	present({winner = winner})


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	_water.uv1_offset.z = _age * 0.12
	for p in 2:
		_streets[p].show_road(_view, delta)
		_ride(p, delta)


func _ride(p: int, delta: float) -> void:
	var rider := _riders[p]
	var goal := KolobezkyStreet.lane_x(_view.lane[p])
	var before := rider.position.x
	rider.position.x = Smooth.num(before, goal, 16.0, delta)
	var way := (rider.position.x - before) / maxf(delta, 0.001)
	var jump: float = _view.air[p] / Logic.JUMP
	rider.position.y = 5.2 * jump * (1.0 - jump)
	rider.position.z = 0.0
	var crashed: bool = _view.crash[p] > 0.0 and not _view.over
	var speed: float = _view.speed[p]
	rider.rotation.z = Smooth.num(rider.rotation.z, clampf(-way * 0.06, -0.4, 0.4), 14.0, delta)
	rider.rotation.x = Smooth.num(rider.rotation.x, 0.5 * (jump - 0.5) if jump > 0.0 else 0.0, 14.0, delta)
	_flames[p].emitting = _view.boost[p] > 0.0 and not crashed and not _view.over
	_scooters[p].rotation.z = Smooth.num(_scooters[p].rotation.z, 1.35 if crashed else 0.0, 12.0, delta)
	_scooters[p].position = Smooth.vec(_scooters[p].position, Vector3(0.7, 0.1, -0.1) if crashed or _view.over else Vector3.ZERO, 9.0, delta)
	var pawn := pawns[p]
	if _view.over:
		pawn.rotation.y = Smooth.angle(pawn.rotation.y, 0.0, 6.0, delta)
		pawn.position = Smooth.vec(pawn.position, Vector3(0, 0.02, 0.5), 8.0, delta)
		return
	if _view.ready_in > 0.0:
		pawn.rotation.y = lerp_angle(0.35 * _streets[p].side, PI, smoothstep(1.6, 0.9, _view.ready_in))
	else:
		pawn.rotation.y = PI
	pawn.position = Smooth.vec(pawn.position, Vector3(-0.15, 0.03, -0.35) if crashed else DECK, 14.0, delta)
	if not crashed:
		pawn.reach("nahoru" if jump > 0.0 else "vpred", 0.12)
	# Hrboly na dlažbě.
	pawn.position.y += 0.012 * sin(_age * 31.0 + p) * minf(1.0, speed / 9.0)
