extends SceneScreen
## Skleník s výstavou. Dva stoly, dva obří výtvory a vzadu porota, která tomu jako jediná nerozumí.

const Logic := preload("res://minihry/motani/logic.gd")
const EYE := Vector3(0, 5.3, 12.6)
const AIM := Vector3(0, 2.3, 0)
const JURY_EYE := Vector3(0, 4.3, 8.2)
const JURY_AIM := Vector3(0, 3.0, -3.0)
const TABLE := Vector3(3.55, 0, 1.2)
const TOP := 1.1
const STAND := 0.9
const SIZE := 1.6
const WORK := ["sype", "motá", "lepí", "hotovo"]

var _sheets: Array[RollSheet] = []
var _bags: Array[Node3D] = []
var _rain: Array[GPUParticles3D] = []
var _tongues: Array[Node3D] = []
var _jury: RollJury
var _view := {}
var _phase := ""
var _done := false
var _winner := -1
var _jump := 0.0


func _build() -> void:
	look(EYE, AIM)
	world.add_child(RollGreenhouse.new())
	_jury = RollJury.new()
	_jury.position = Vector3(0, 0.45, -3.2)
	world.add_child(_jury)
	_step(Vector3(0, 0.225, -3.7), Vector3(6.6, 0.45, 2.6))
	_step(Vector3(0, 0.75, -4.15), Vector3(5.2, 0.6, 0.9))
	for p in 2:
		var at := _table(p)
		Look.paint(Look.add(world, "motani_stul", at), Ui.PLAYER[p])
		_step(at + Vector3(0, STAND / 2.0, -1.62), Vector3(4.6, STAND, 0.9))
		var sheet := RollSheet.new()
		sheet.position = at + Vector3(0, TOP, 0.1)
		world.add_child(sheet)
		_sheets.append(sheet)
		_bags.append(Look.add(world, "motani_pytel", at, 0.0, 0.95))
		_tongues.append(Look.add(world, "motani_jazyk", at, 0.0, 0.95))
		var rain := _herbs()
		world.add_child(rain)
		_rain.append(rain)
		actor(p, at + Vector3(0, STAND, -1.62), 0.0, SIZE)
	crowd([Vector3(-1.9, 1.05, -4.1), Vector3(0, 1.05, -4.1), Vector3(1.9, 1.05, -4.1), Vector3(-4.4, 0, -3.6)] as Array[Vector3], 0.0, 1.45)
	hud.sign(_names, "Motání")
	title("")


func _step(at: Vector3, size: Vector3) -> void:
	var node := MeshInstance3D.new()
	node.mesh = Shapes.box(size)
	node.material_override = Look.world_surface("drevo", 0.7, Color(0.80, 0.56, 0.34))
	node.position = at
	world.add_child(node)


func _table(p: int) -> Vector3:
	return TABLE * Vector3(-1.0 if p == 0 else 1.0, 1, 1)


## Bylinky padající z pytle.
func _herbs() -> GPUParticles3D:
	var rain := GPUParticles3D.new()
	rain.amount = 60
	rain.lifetime = 0.55
	var move := ParticleProcessMaterial.new()
	move.direction = Vector3.DOWN
	move.spread = 9.0
	move.initial_velocity_min = 1.2
	move.initial_velocity_max = 2.2
	move.gravity = Vector3(0, -8, 0)
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	move.emission_sphere_radius = 0.13
	move.scale_min = 0.5
	move.scale_max = 1.5
	move.color = Color("7fb83e")
	rain.process_material = move
	rain.draw_pass_1 = Look._chip(0.14)
	rain.emitting = false
	return rain


func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	_view = view
	countdown(view.ready_in, "SYPAT!")
	for p in 2:
		_sheets[p].show_state(view.fill[p], view.roll[p], view.seal[p], first)
		if news("step%d" % p, view.step[p]):
			_cheer_step(p, view.step[p])
	_jury.show_points(view.points)
	if view.phase == "porota":
		_judge(view, first)
		return
	clock(maxf(view.limit[0], view.limit[1]) if view.phase == "prace" and view.step.min() < 3 else -1.0, Logic.LIMITS[1])
	note("Sype se podle čárkované čáry na telefonu." if view.step.min() == 0 else "Porota cení přesnost i rychlost.")
	for p in 2:
		corner(p, WORK[view.step[p]] if view.phase == "prace" else "leští stůl")


func _cheer_step(p: int, step: int) -> void:
	var at := _table(p) + Vector3(0, 3.6, 0.6)
	pop(at, ["", "NASYPÁNO!", "ZAVINUTO!", "ZALEPENO!"][step], [Ui.GOLD, Ui.LEAF, Ui.GOLD, Ui.ROSE][step], 0.55)
	pawns[p].squash(0.5)
	if step == 3:
		Look.burst(world, _sheets[p].position + Vector3(0, 1.0, 0.3), [Color("ffb0c0"), Color("ffe6ec")] as Array[Color], 40, 4.0, 0.1, false, 0.9)


func _judge(view: Dictionary, first: bool) -> void:
	clock(-1.0, 1.0)
	if _phase != "porota":
		_phase = "porota"
		travel(JURY_EYE, JURY_AIM, 0.01 if first else 1.1)
	if news("shown", view.shown):
		shake(0.25)
		var spot := _jury.position + Vector3(RollJury.PLACES[view.shown - 1], 3.0, 0.6)
		pop(spot, ["SYPÁNÍ", "MOTÁNÍ", "LEPENÍ"][view.shown - 1], Ui.CREAM, 0.4)
		fans[view.shown - 1].hop()
	for i in view.shown:
		fans[i].reach("nahoru")
	var sums := [0, 0]
	for p in 2:
		for n: int in view.points[p]:
			sums[p] += n
		score(p, sums[p], 0)
		corner(p, "známky poroty")
	if not view.over:
		note("Známky za sypání, motání a lepení. Nejvíc je sto.")
		return
	note("")
	if _done:
		return
	_done = true
	_winner = -1 if sums[0] == sums[1] else (0 if sums[0] > sums[1] else 1)
	_jump = 1.0 if first else 0.0
	for p in 2:
		_sheets[p].smoking = p == _winner
		if p != _winner and _winner >= 0:
			_sheets[p].collapse()
	if _winner >= 0:
		pawns[_winner].ring.visible = false
		var x := _table(_winner).x
		travel(Vector3(x * 0.72, 4.9, 11.2), Vector3(x * 0.72, 3.5, 0), 0.01 if first else 1.0)
	else:
		travel(EYE, AIM + Vector3(0, 1.0, 0), 1.0)
	present({winner = _winner})


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	for p in 2:
		if _done:
			_after(p, delta)
		else:
			_work(p, delta)


## Figurka chodí za stolem podle toho, kde má zrovna práci.
func _work(p: int, delta: float) -> void:
	var at := _table(p)
	var step: int = _view.step[p]
	var busy: bool = _view.phase == "prace" and _view.rest[p] <= 0.0
	var sheet := _sheets[p]
	var x: float = 0.0
	match step:
		0:
			x = (_view.bag[p] - 0.5) * RollSheet.LONG
		1:
			x = 0.9 * sin(_view.roll[p][0] * TAU * 1.5)
		3:
			x = (sheet.lick() - 0.5) * RollSheet.LONG if sheet.lick() < _view.seal[p][0] else 0.0
		_:
			x = -0.5 * RollSheet.LONG
	var pawn := pawns[p]
	var goal := at.x + x
	var speed := (goal - pawn.position.x) * 6.0
	pawn.position.x = Smooth.num(pawn.position.x, goal, 9.0, delta)
	pawn.stride(minf(absf(speed), 3.0), delta)
	pawn.reach("vpred" if step < 3 or sheet.lick() < _view.seal[p][0] else "klid")
	# Pytel.
	var bag := _bags[p]
	var pouring := step == 0 and busy
	bag.visible = step == 0
	bag.position = Vector3(pawn.position.x, 2.95 + 0.05 * sin(_age * 17.0) * float(pouring), at.z - 0.05)
	bag.rotation.z = 0.12 * sin(_age * 19.0) * float(pouring)
	_rain[p].position = bag.position + Vector3(0, -0.12, 0)
	_rain[p].emitting = pouring
	# Jazyk jede po švu.
	var tongue := _tongues[p]
	var licking: bool = step == 2 or (step == 3 and sheet.lick() < _view.seal[p][0])
	tongue.visible = licking
	var t := sheet.lick()
	tongue.position = Vector3(at.x + (t - 0.5) * RollSheet.LONG, TOP + sheet.top(t) - 0.12 + (0.55 + 0.08 * sin(_age * 5.0) if step == 2 else 0.0), at.z + 0.15)
	tongue.rotation = Vector3(-0.35, 0, -0.35 if step == 3 else 0.12 * sin(_age * 3.0))


## Vítěz vyskočí na svůj výtvor, který mezitím kouří jako lokomotiva.
func _after(p: int, delta: float) -> void:
	_bags[p].visible = false
	_tongues[p].visible = false
	_rain[p].emitting = false
	var pawn := pawns[p]
	pawn.stride(0.0, delta)
	if p != _winner:
		return
	_jump = minf(1.0, _jump + delta / 0.7)
	var from := _table(p) + Vector3(0, STAND, -1.62)
	var to := _sheets[p].position + Vector3(0, _sheets[p].top(0.5) - 0.12, 0.05)
	pawn.position = from.lerp(to, _jump) + Vector3(0, sin(_jump * PI) * 1.4, 0)
