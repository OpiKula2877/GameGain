extends ValhallaActivity
## Runový kámen na nádvoří, svítící runy a havran, který to celé komentuje.

## Runa svítí hned po naťukání takhle dlouho.
const ECHO := 0.35
const STONE := Vector3(0, 0, -0.4)
## Velikost runy v důlku.
const R := 0.36

var _signs: Array[Node3D] = []
var _inks: Array[StandardMaterial3D] = []
var _lamps: Array[OmniLight3D] = []
var _glow: Array[float] = [0, 0, 0, 0, 0, 0]
var _echo := 0.0
var _echo_rune := -1
var _raven: Node3D
var _caw := 0.0
var _pips: Array[MeshInstance3D] = []
var _over := false


func _build() -> void:
	look(Vector3(0, 3.0, 9.6), Vector3(0, 2.5, 0))
	var yard := ValhallaYard.new(Rect2(-7, -3.6, 14, 8), [Vector3(-3.1, 0, -0.9), Vector3(3.1, 0, -0.9)] as Array[Vector3])
	world.add_child(yard)
	yard.cloud(Vector3(-7.0, 1.6, -7.0), 1.5)
	yard.cloud(Vector3(7.0, 2.6, -8.0), 1.6)
	for x: float in [-5.0, 5.0]:
		Look.add(world, "valhala_socha", Vector3(x, 0, -1.9), -signf(x) * 0.35, 0.85)
	Look.add(world, "runy_kamen", STONE)
	for i in 6:
		_sign(i)
	_raven = Look.add(world, "runy_havran", STONE + Vector3(1.42, 4.3, 0.05), -0.4, 1.0)
	for i in 3:
		var pip := Shapes.add(world, Shapes.ball(0.12), Ui.MUTED.darkened(0.5), STONE + Vector3(-0.32 + 0.32 * i, 4.44, 0.46))
		_pips.append(pip)
	actor(_who(), Vector3(2.35, 0, 1.0), -0.5, 1.15)
	crowd([Vector3(-2.5, 0, 0.8), Vector3(-4.1, 0, 0.7), Vector3(4.1, 0, 0.7)] as Array[Vector3], 0.0, 1.1)


## Důlky jsou na kameni stejně jako tlačítka na telefonu.
func _sign(i: int) -> void:
	var node := Node3D.new()
	node.position = STONE + Vector3(-0.82 + 1.64 * (i % 2), 3.65 - 1.3 * (i / 2), 0.47)
	world.add_child(node)
	var ink := Shapes.material(RuneSigns.COLORS[i], 1.0)
	for l: Array in RuneSigns.LINES[i]:
		var from := Vector3(l[0], l[1], 0) * R
		var to := Vector3(l[2], l[3], 0) * R
		var bar := CapsuleMesh.new()
		bar.radius = 0.055
		bar.height = from.distance_to(to) + 0.1
		var part := MeshInstance3D.new()
		part.mesh = bar
		part.material_override = ink
		part.position = (from + to) / 2.0
		part.rotation.z = (to - from).angle_to(Vector3.UP) * (-1.0 if to.x > from.x else 1.0)
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(part)
	_signs.append(node)
	_inks.append(ink)
	var light := lamp(node.position + Vector3(0, 0, 0.7), RuneSigns.COLORS[i], 0.0, 3.0)
	_lamps.append(light)


func _update(view: Dictionary) -> void:
	_show_activity(view, 16.0, "" if view.phase != "hra" else ("Teď to naťukat." if view.input else "Zapamatovat řadu."))
	var next_row := news("row", view.row)
	if news("typed", [view.row, view.entered, view.phase]) and view.phase != "priprava":
		_answer(view, next_row)
	if view.phase == "vysledek" and not _over:
		_over = true
		travel(Vector3(0, 3.4, 11.4), Vector3(0, 3.4, 0), 0.7)
	for i in 3:
		var color := Ui.LEAF if i < view.points else (Ui.GOLD if i == view.row and view.phase == "hra" else Ui.MUTED.darkened(0.5))
		var material := _pips[i].material_override as StandardMaterial3D
		material.albedo_color = color
		material.emission_enabled = i < view.points
		material.emission = color


func _answer(view: Dictionary, next_row: bool) -> void:
	if view.last.is_empty() or (view.entered == 0 and not next_row and view.phase == "hra"):
		return
	_echo = ECHO
	_echo_rune = view.last.rune
	pawns[0].hop()
	if not view.last.right:
		_caw = 0.8
		pop(_raven.position + Vector3(0.9, 0.3, 0.4), "KRÁ!", Ui.ROSE, 0.5)
		shake(0.3)
	elif view.entered == 0 or view.phase == "vysledek":
		pop(Vector3(-2.6, 3.0, 0.8), "SEDÍ!", Ui.LEAF, 0.6)
		cheer(0.8)


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	_echo = maxf(0.0, _echo - delta)
	_caw = maxf(0.0, _caw - delta)
	for i in 6:
		var on: bool = i == _view.lit or (_echo > 0.0 and i == _echo_rune)
		_glow[i] = Smooth.num(_glow[i], 1.0 if on else 0.0, 26.0 if on else 14.0, delta)
		_inks[i].albedo_color = RuneSigns.COLORS[i].darkened(0.62 * (1.0 - _glow[i]))
		_inks[i].emission_energy_multiplier = 0.12 + 2.4 * _glow[i]
		_lamps[i].light_energy = 3.0 * _glow[i]
		_signs[i].scale = Vector3.ONE * (1.0 + 0.18 * _glow[i])
	# Havran se dívá na runu, která svítí, a po chybě se směje.
	var turn := -0.4 if _view.lit < 0 else (-0.9 if _view.lit % 2 == 0 else -0.1)
	_raven.rotation = Vector3(0.35 * sin(_age * 30.0) * minf(1.0, _caw * 3.0), Smooth.angle(_raven.rotation.y, turn, 9.0, delta), 0)
