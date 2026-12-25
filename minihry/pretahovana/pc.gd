extends SceneScreen
## Přetahovaná přes kaluž na návsi. Ostatní figurky fandí.

const STAND := 2.7
const PUDDLE := 1.25

var _team: Array[Node3D] = []
var _rope: Node3D
var _hands: Array[Node3D] = []
var _crowd: Array[Pawn] = []
var _pos := 0.0
var _goal := 0.0
var _pull := 0.0
var _over := false
var _lean: Array[float] = [0.0, 0.0]
var _next_hop := 0.0


func _build() -> void:
	look(Vector3(0, 2.6, 8.2), Vector3(0, 1.05, 0))
	Look.add_evening(world, 0.012)
	Look.plate(world, "trava", Vector2(140, 140), 0.42, Color(1.5, 1.35, 0.95))
	world.add_child(Ground.meadow(Rect2(-13, -11, 26, 16), 7000,
			func(x: float, z: float) -> bool: return Vector2(x, z * 1.5).length() > PUDDLE + 0.35 and not (absf(x) < 5.2 and absf(z - 0.2) < 0.45),
			_random))
	var mud := Look.plate(world, "blato", Vector2.ONE, 0.6)
	var disc := CylinderMesh.new()
	disc.top_radius = PUDDLE
	disc.bottom_radius = PUDDLE + 0.2
	disc.height = 0.05
	disc.radial_segments = 48
	mud.mesh = disc
	mud.scale.z = 0.72
	(mud.material_override as StandardMaterial3D).metallic_specular = 0.9
	(mud.material_override as StandardMaterial3D).normal_scale = 0.45
	(mud.material_override as StandardMaterial3D).albedo_color = Color(0.62, 0.55, 0.5)
	for i in 15:
		var a := TAU * i / 15.0
		Look.add(world, "kamen", Vector3(cos(a) * (PUDDLE + 0.2), 0, sin(a) * (PUDDLE + 0.2) * 0.72), a * 3.0, 0.24)
	for i in 9:
		Look.add(world, "plot", Vector3((i - 4) * 1.5, 0, -4.4), 0.0, 1.35)
	for spec: Array in [["chata", -6.5, -8.5, 1.7, 0.3], ["chata", 6.8, -9.0, 1.8, -0.3], ["strom", -2.8, -8.0, 1.7, 0.0],
			["strom", 2.6, -9.5, 2.0, 1.0], ["jedle", 0.2, -11.0, 2.2, 0.0], ["jedle", -10.5, -8.0, 2.0, 0.0],
			["jedle", 10.8, -8.0, 2.1, 0.0], ["panelak", -14.0, -27.0, 2.6, 0.2], ["panelak", 1.0, -31.0, 2.6, 0.0],
			["panelak", 15.0, -27.0, 2.6, -0.2], ["lucerna", -4.9, -3.0, 1.5, 0.0], ["lucerna", 4.9, -3.0, 1.5, PI]]:
		Look.add(world, spec[0], Vector3(spec[1], 0, spec[2]), spec[4], spec[3])
	lamp(Vector3(-4.4, 1.7, -2.7), Color("ff9a4a"), 1.6, 5.0)
	lamp(Vector3(4.4, 1.7, -2.7), Color("ff9a4a"), 1.6, 5.0)
	_rope = Look.add(world, "lano", Vector3(0, 0.72, 0.62))
	for p in 2:
		var side := -1.0 if p == 0 else 1.0
		var holder := Node3D.new()
		holder.position = Vector3(side * STAND, 0, 0)
		world.add_child(holder)
		_team.append(holder)
		actor(p, Vector3.ZERO, -side * 0.85, 1.5, holder)
		_hands.append(Look.add(_rope, "ruce", Vector3(side * (STAND - 0.35), 0, 0), 0.0, 1.5))
	var fans := spectators()
	for i in fans.size():
		var fan := Pawn.new(fans[i], i % 2)
		fan.position = Vector3((i - (fans.size() - 1) / 2.0) * 1.75, 0, -2.9)
		fan.scale = Vector3.ONE * 1.15
		fan.ring.visible = false
		world.add_child(fan)
		_crowd.append(fan)


func _update(view: Dictionary) -> void:
	_pull = clampf(_pull + absf(view.pos - _goal) * 0.12, 0.0, 1.0)
	_goal = view.pos
	if not view.over:
		for p in 2:
			corner(p, "vede" if _goal * (1 if p == 1 else -1) > 0.0 else "drží")
		title("Připravit…" if view.ready_in > 0.0 else str(ceili(view.left)))
		return
	title("A je tam!" if _goal != 0.0 else "Remíza!")
	if _over:
		return
	_over = true
	if _goal == 0.0:
		return
	var winner := 0 if _goal < 0.0 else 1
	pawns[winner].sway(0.0)
	pawns[1 - winner].fall()
	pawns[winner].celebrate()
	for p in 2:
		_hands[p].hide()
	corner(winner, "vyhrává")
	corner(1 - winner, "v kaluži")
	create_tween().tween_property(_team[1 - winner], "position:x", 0.0, 0.3)
	Look.burst(world, Vector3(0, 0.15, 0.2), [Color("5a3b22"), Color("3a2416"), Color("7a5533")] as Array[Color], 120, 5.5, 0.12)
	shake()
	confetti(Vector3(-STAND if winner == 0 else STAND, 1.6, 0.4))


func _process(delta: float) -> void:
	super(delta)
	_pos = lerpf(_pos, _goal, 1.0 - exp(-delta * 9.0))
	_pull = maxf(0.0, _pull - delta * 1.5)
	var shift := _pos / 100.0 * (STAND - PUDDLE * 0.55)
	_rope.position.x = shift
	_rope.position.y = lerpf(_rope.position.y, 0.08, 1.0 - exp(-delta * 7.0)) if _over and _goal != 0.0 \
			else 0.72 + sin(_age * 31.0) * 0.012 * _pull
	for p in 2:
		var side := -1.0 if p == 0 else 1.0
		if not pawns[p].down:
			_team[p].position.x = side * STAND + shift
		if not _over:
			_lean[p] = lerpf(_lean[p], 0.2 + 0.12 * _pull * (1.0 + sin(_age * 15.0 + p * 2.0)), 1.0 - exp(-delta * 10.0))
			pawns[p].sway(-side * _lean[p])
	_next_hop -= delta
	if _next_hop <= 0.0 and not _crowd.is_empty():
		_next_hop = 0.12 if _over else randf_range(0.25, 0.7)
		_crowd.pick_random().hop()
