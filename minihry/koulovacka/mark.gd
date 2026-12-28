class_name KoulovackaMark
extends Node3D
## Místo dopadu na sněhu: terč v barvě házejícího a tečkovaný oblouk k němu.

const DOTS := 13

var _target: Node3D
var _outer: MeshInstance3D
var _under: MeshInstance3D
var _dots: Array[MeshInstance3D] = []


func _init(player: int) -> void:
	var color: Color = Ui.PLAYER[player]
	_target = Node3D.new()
	add_child(_target)
	# Tmavý podklad, ať terč na sněhu nezaniká.
	_under = _ring(0.54, 0.86, Ui.NIGHT, 0.03, 0.0)
	_outer = _ring(0.61, 0.79, color, 0.05)
	_ring(0.0, 0.26, Ui.NIGHT, 0.03, 0.0)
	_ring(0.0, 0.18, color, 0.05)
	for i in 2:
		var bar := Shapes.add(_target, Shapes.box(Vector3(1.9 if i == 0 else 0.1, 0.02, 0.1 if i == 0 else 1.9)), color, Vector3(0, 0.05, 0), Vector3.ZERO, 0.35)
		_shine_through(bar)
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in DOTS:
		var dot := Shapes.add(self, Shapes.ball(0.085), color, Vector3.ZERO, Vector3.ZERO, 0.35)
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_dots.append(dot)


func _ring(inner: float, outer: float, color: Color, height: float, glow := 0.35) -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.inner_radius = inner
	torus.outer_radius = outer
	torus.ring_segments = 6
	var ring := Shapes.add(_target, torus, color, Vector3(0, height, 0), Vector3.ZERO, glow)
	ring.scale.y = 0.25
	if glow > 0.0:
		_shine_through(ring)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return ring


## Terč je slabě vidět i přes barikádu a hromadu, jinak by se za nimi mířilo naslepo.
func _shine_through(node: MeshInstance3D) -> void:
	var material := node.material_override as StandardMaterial3D
	var ghost: StandardMaterial3D = material.duplicate()
	ghost.no_depth_test = true
	ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost.albedo_color.a = 0.4
	material.next_pass = ghost


## Při nápřahu ukáže oblouk od ruky k místu dopadu.
func aim(from: Vector2, to: Vector2, arc: float, hand: float) -> void:
	visible = true
	_target.position = Vector3(to.x, 0, to.y)
	_widen(1.0)
	for i in DOTS:
		var t := (i + 1.0) / (DOTS + 1.0)
		var at := from.lerp(to, t)
		_dots[i].visible = true
		_dots[i].position = Vector3(at.x, hand * (1.0 - t) + 4.0 * arc * t * (1.0 - t), at.y)


## Za letu zůstane jen terč, kruh se stahuje, jak se koule blíží.
func land(to: Vector2, done: float) -> void:
	visible = true
	_target.position = Vector3(to.x, 0, to.y)
	_widen(lerpf(1.7, 0.75, done))
	for d in _dots:
		d.visible = false


func _widen(size: float) -> void:
	_outer.scale = Vector3(size, 0.25, size)
	_under.scale = _outer.scale
