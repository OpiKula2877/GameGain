class_name PinecBall
extends Node3D
## Míček. Místo nad stolem je v pohledu, výšku a stopu si dopočítá z toho, jak daleko v letu je.
## Nic si nepamatuje, takže scéna otevřená uprostřed výměny ukáže rovnou správný let.

const Logic := preload("res://minihry/pinec/logic.gd")
const RADIUS := 0.165
const TABLE := 0.95
## V které části letu se míček odrazí na soupeřově půlce.
const BOUNCE := 0.7
const GHOSTS := 9

var _model: Node3D
var _spot: MeshInstance3D
var _ghosts: Array[MeshInstance3D] = []
var _paint: Array[StandardMaterial3D] = []


func _init() -> void:
	_model = Look.add(self, "pinec_micek", Vector3.ZERO, 0.0, RADIUS * 2.0)
	var disc := CylinderMesh.new()
	disc.top_radius = RADIUS * 1.15
	disc.bottom_radius = RADIUS * 1.15
	disc.height = 0.004
	_spot = MeshInstance3D.new()
	_spot.mesh = disc
	_spot.material_override = _clear(Color(0.03, 0.05, 0.05, 0.5))
	_spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spot.top_level = true
	add_child(_spot)
	for i in GHOSTS:
		var ghost := MeshInstance3D.new()
		ghost.mesh = Shapes.ball(RADIUS * (0.92 - 0.075 * i))
		_paint.append(_clear(Color.WHITE))
		ghost.material_override = _paint[i]
		ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ghost.top_level = true
		add_child(ghost)
		_ghosts.append(ghost)


static func _clear(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	return m


## Výška středu míčku. Odraz je na stole, minutý míček spadne na zem a ještě poskočí.
static func height(k: float) -> float:
	var low := TABLE + RADIUS
	if k < BOUNCE:
		var s := k / BOUNCE
		return lerpf(1.38, low, s) + 2.1 * s * (1.0 - s)
	var t := (k - BOUNCE) / (1.0 - BOUNCE)
	var fall := low + 0.78 * t - 0.4 * t * t
	if fall > RADIUS:
		return fall
	# Dopad na zem nastane v t = 2,5, dál jsou jen čím dál menší skoky.
	var after := (t - 2.5) * 0.8
	return RADIUS + absf(sin(after * PI)) * 0.4 * exp(-after * 0.9)


static func spot(ball: Dictionary) -> Vector3:
	var at := Logic.place(ball)
	return Vector3(at.x, height(ball.t), at.y)


func show_ball(ball: Dictionary, resting: bool, tint: Color) -> void:
	position = spot(ball)
	_model.rotation = Vector3(ball.t * 9.0, ball.bend * ball.t * 8.0, -ball.t * 14.0 * signf(ball.from.x))
	var over_table := absf(position.x) < Logic.HALF.x and absf(position.z) < Logic.HALF.y
	_spot.global_position = Vector3(position.x, TABLE + 0.004 if over_table else 0.02, position.z)
	_spot.visible = not resting
	var spin := clampf(absf(ball.bend) / 1.0, 0.0, 1.0)
	var fast := clampf((0.95 - ball.flight) / 0.4, 0.0, 1.0)
	for i in GHOSTS:
		var t: float = ball.t - (i + 1) * 0.026
		_ghosts[i].visible = not resting and t > 0.0 and ball.t < 1.4
		if not _ghosts[i].visible:
			continue
		_ghosts[i].global_position = spot(ball.merged({t = t}, true))
		var color := Color("fff3d6").lerp(tint, spin)
		_paint[i].albedo_color = Color(color, (0.32 + 0.4 * maxf(spin, fast)) * (1.0 - i / float(GHOSTS)))
