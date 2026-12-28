class_name OknaPane
extends Node3D
## Jedno okno na fasádě: tma, světlo, diskotéka, naštvaný soused, nebo zatažená roleta s flekem barvy.

const SIZE := Vector3(1.52, 1.04, 0.05)
const NIGHT := Color("0d1230")
const LIGHTS := {svetlo = Color("ffb84a"), zlate = Color("e83aa8"), soused = Color("b81f1f")}

static var _paints := {}

var kind := ""
var painter := -1

var _glass: MeshInstance3D
var _lamp: OmniLight3D
var _inside: Node3D
var _blind: Node3D
var _splat: Node3D
var _age := 0.0
var _left := 0.0


func _init() -> void:
	_glass = Shapes.add(self, Shapes.box(SIZE), NIGHT, Vector3(0, 0, -0.34))
	_glass.material_override = _paint("")
	for bar: Array in [[Vector3(0.05, 1.04, 0.05), Vector3(0.28, 0, -0.29)], [Vector3(0.48, 0.05, 0.05), Vector3(0.52, 0.2, -0.29)]]:
		var node := Shapes.add(self, Shapes.box(bar[0]), Color.WHITE, bar[1])
		node.material_override = _paint("pricka")
	_lamp = OmniLight3D.new()
	_lamp.position = Vector3(0, 0.1, 1.5)
	_lamp.omni_range = 3.2
	_lamp.visible = false
	add_child(_lamp)


## Sdílené povrchy skel, ať se nedělá nový pro každé okno.
static func _paint(name: String) -> StandardMaterial3D:
	if not _paints.has(name):
		var m := Shapes.material(NIGHT)
		m.roughness = 0.15
		if name == "pricka":
			m = Shapes.material(Color("dfe6f5"))
		elif name != "":
			m = Shapes.material(LIGHTS[name], {svetlo = 1.0, zlate = 0.75, soused = 0.5}[name])
		_paints[name] = m
	return _paints[name]


## thrown = barva teprve letí, takže flek naskočí o chvilku později.
func show_window(w: Dictionary, thrown: bool) -> void:
	_left = w.left
	if w.kind != kind:
		kind = w.kind
		_age = 0.0
		_glass.material_override = _paint(kind)
		_lamp.visible = kind != ""
		_furnish()
	if w.owner != painter:
		painter = w.owner
		_cover(0.13 if thrown else 0.0)


func _furnish() -> void:
	if _inside:
		_inside.queue_free()
		_inside = null
	if kind == "":
		return
	# Na souseda svítí bílá, rudá je jen stěna za ním.
	_lamp.light_color = Color("ffe0d0") if kind == "soused" else LIGHTS[kind]
	if kind == "zlate":
		_inside = Look.add(self, "okna_koule", Vector3(-0.1, 0.02, -0.05), 0.0, 1.15)
	elif kind == "soused":
		_inside = Look.add(self, "okna_soused", Vector3(-0.1, -0.52, 0.02), 0.0, 1.06)


func _cover(delay: float) -> void:
	for node: Node3D in [_blind, _splat]:
		if node:
			node.queue_free()
	_blind = null
	_splat = null
	if painter < 0:
		return
	var tint: Color = Ui.PLAYER[painter]
	_blind = Node3D.new()
	add_child(_blind)
	for i in 6:
		Shapes.add(_blind, Shapes.box(Vector3(1.5, 0.15, 0.05)), tint.darkened(0.45), Vector3(0, 0.43 - i * 0.172, -0.2), Vector3(-0.25, 0, 0), 0.12)
	_splat = Look.add(self, "okna_fleka", Vector3(0, 0, -0.06), 0.0, 0.88)
	_splat.rotation.z = fmod(position.x * 3.1 + position.y * 1.7, 0.7) - 0.35
	Look.paint(_splat, tint, 0.35)
	if delay <= 0.0:
		return
	_blind.visible = false
	_splat.scale = Vector3.ONE * 0.01
	var t := create_tween()
	t.tween_interval(delay)
	t.tween_callback(func() -> void:
		if _blind:
			_blind.visible = true)
	t.tween_property(_splat, "scale", Vector3.ONE * 0.88, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if kind == "":
		return
	_age += delta
	var power := minf(1.0, _age * 9.0)
	# Než zhasne, zabliká.
	if _left < 0.45 and fmod(_left, 0.15) < 0.06:
		power *= 0.35
	_glass.visible = power > 0.5
	_lamp.light_energy = power * (1.1 if kind == "soused" else 1.5)
	match kind:
		"zlate":
			_inside.rotation.y += delta * 3.4
			_lamp.light_color = Color.from_hsv(fmod(_age * 0.9, 1.0), 0.6, 1.0)
		"soused":
			# Vyskočí zpod parapetu a mává pánví.
			_inside.position.y = -0.52 - 0.8 * pow(1.0 - minf(1.0, _age * 5.0), 2.0)
			_inside.rotation.z = 0.1 * sin(_age * 17.0)
