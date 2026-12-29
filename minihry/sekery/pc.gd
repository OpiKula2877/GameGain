extends ValhallaActivity
## Nádvoří s točícím se štítem. Figurka pod ním hází sekery přes hlavu.

const CENTER := Vector3(0, 3.9, 0)
## Jak daleko od středu štítu je hlava zaseknuté sekery.
const REACH := 1.02
const HAND := Vector3(0.62, 1.5, 0.75)
const FLIGHT := 0.11
const FOREIGN := Color("6d6478")

var _shield: Node3D
var _axes: Array[Node3D] = []
var _ready_axe: Node3D
var _flying: Node3D
var _flight := 0.0
var _hit := false
var _over := false


func _build() -> void:
	look(Vector3(0, 2.9, 9.4), Vector3(0, 2.65, 0))
	var yard := ValhallaYard.new(Rect2(-7, -3.6, 14, 8), [Vector3(-3.7, 0, -0.6), Vector3(3.7, 0, -0.6)] as Array[Vector3])
	world.add_child(yard)
	yard.flag(Vector3(-5.2, 0, -1.8), Color("b3242e"), 0.15)
	yard.flag(Vector3(5.2, 0, -1.8), Color("15807c"), -0.15)
	yard.cloud(Vector3(-6.5, 1.0, -7.0), 1.4)
	yard.cloud(Vector3(7.0, 2.2, -8.0), 1.6)
	Look.add(world, "sekery_stojan", Vector3(0, 0, -0.35))
	_shield = Look.add(world, "sekery_stit", CENTER)
	spot(Vector3(-3, 7, 8), CENTER, Color("ffe6bd"), 2.6, 26.0)
	actor(_who(), Vector3(0, 0, 0.75), 0.0, 1.1)
	_ready_axe = _axe(world, Ui.PLAYER[_who()])
	_ready_axe.position = HAND
	crowd([Vector3(-2.7, 0, 0.5), Vector3(-4.8, 0, 0.9), Vector3(2.7, 0, 0.5), Vector3(4.8, 0, 0.9)] as Array[Vector3], 0.0, 1.1)


func _axe(parent: Node3D, color: Color) -> Node3D:
	var node := Look.add(parent, "sekery_sekera")
	Look.paint(node, color, 0.15)
	return node


## Místo na štítu, úhel 0 je dole.
func _stick(node: Node3D, angle: float) -> void:
	var turn := deg_to_rad(angle)
	node.position = Basis(Vector3.BACK, turn) * Vector3(0, -REACH, 0) + Vector3(0, 0, 0.2)
	node.rotation.z = turn


func _update(view: Dictionary) -> void:
	_show_activity(view, 13.0, "Trefit prázdné místo. Cizí sekery se neničí, jen urážejí.")
	_shield.rotation.z = deg_to_rad(view.angle)
	var fresh := news("throws", view.throws)
	if fresh and not view.last.is_empty():
		_throw(view.last.hit)
	while _axes.size() < view.axes.size():
		var i := _axes.size()
		var mine: bool = i >= 5
		var node := _axe(_shield, Ui.PLAYER[_who()] if mine else FOREIGN)
		_stick(node, view.axes[i])
		_axes.append(node)
		# Čerstvá sekera se na štítu objeví, až doletí.
		if mine and fresh:
			node.visible = false
	# Velký nápis je v horní třetině, štít mu uhne dolů.
	if view.phase == "vysledek" and not _over:
		_over = true
		travel(Vector3(0, 3.6, 11.0), Vector3(0, 3.7, 0), 0.7)
	_ready_axe.visible = view.ready
	if view.ready:
		pawns[0].reach("nahoru", 0.2)


func _throw(hit: bool) -> void:
	if _flying:
		_flying.queue_free()
	_hit = hit
	_flight = 0.0
	_flying = _axe(world, Ui.PLAYER[_who()])
	_flying.position = HAND
	pawns[0].reach("vpred", 0.08)
	pawns[0].hop()


func _process(delta: float) -> void:
	super(delta)
	if _ready_axe.visible:
		_ready_axe.rotation.z = 0.08 * sin(_age * 5.0)
	if _flying == null:
		return
	var before := _flight
	_flight += delta
	var target := CENTER + Vector3(0, -REACH, 0.2)
	if _flight < FLIGHT:
		_flying.position = HAND.lerp(target, _flight / FLIGHT)
		return
	if before < FLIGHT:
		_land(target)
	if _hit or _flying == null:
		return
	var t := _flight - FLIGHT
	_flying.position = target + Vector3(2.6 * t, 1.2 * t - 6.0 * t * t, 1.0 + t)
	_flying.rotation.z = -13.0 * t
	if _flying.position.y < 0.15:
		_flying.queue_free()
		_flying = null


func _land(target: Vector3) -> void:
	if _hit:
		_axes[-1].visible = true
		_flying.queue_free()
		_flying = null
		pop(target + Vector3(2.0, -0.4, 0.8), "TŘÍSK!", Ui.LEAF, 0.5)
		Look.burst(world, target + Vector3(0, 0, 0.3), [Color("c98a4a"), Color("f0d9a8")] as Array[Color], 30, 3.0, 0.08, false, 0.8)
		shake(0.4)
		cheer(0.8)
	else:
		pop(target + Vector3(2.0, -0.4, 0.8), "CINK!", Ui.ROSE, 0.5)
		Look.burst(world, target + Vector3(0, 0, 0.3), [Color("ffd35e"), Color.WHITE] as Array[Color], 26, 4.0, 0.08, true, 0.5)
		shake(0.25)
		pawns[0].squash(0.7)
