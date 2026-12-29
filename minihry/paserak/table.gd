class_name PaserakTable
extends Node3D
## Celní stůl jednoho pašeráka: tři tašky, pěnová ruka a rentgen, který sjede na prohledávanou.
## Všechno se počítá z pohledu a z času rentgenu, takže po výpadku naskočí rovnou správně.

const Logic := preload("res://minihry/paserak/logic.gd")
const KINDS: Array[String] = ["paserak_kufr", "paserak_batoh", "paserak_taska"]
const GOODS := {trpaslik = "trpaslik", petarda = "petardy_svazek", konopi = "konopi"}
const JUNK: Array[String] = ["kachna", "pizza_ponozka", "pizza_zuby", "pizza_salam"]
const TOP := 0.95
const STEP := 1.42
const BAG_SIZE := 1.08
## Kdy je rentgen dole, kdy taška zprůsvitní a kdy propašované zboží vyskočí.
const DOWN := 0.9
const GLASS := 1.15
const JUMP := Logic.REVEAL + 0.35

var smuggler: int
## Za jak dlouho se tašky zase zavrtí, řídí scéna.
var wobble := [0.0, 0.0, 0.0]

var _bags: Array[Node3D] = []
var _hand: Node3D
var _frame: Node3D
var _scan: MeshInstance3D
var _beacons: Array[MeshInstance3D] = []
var _glow: OmniLight3D
var _goods: Node3D
var _junk: Node3D
var _round := -1
var _hand_bag := -1
var _frame_bag := -1
var _glass_bag := -1
var _goods_bag := -1
var _time := 0.0
var _age := 0.0
var _found := false
## Jak vysoko nad stolem rentgen zase odjel, na konci hry jde pryč.
var _lift := 0.0
var _leaving := false
var _lights := {}

static var _rays := {}


func _init(player: int) -> void:
	smuggler = player
	Look.add(self, "paserak_stul")
	for i in 3:
		var bag := Look.add(self, KINDS[i], at(i), 0.0, BAG_SIZE)
		Look.paint(bag, Ui.PLAYER[player], 0.25)
		_bags.append(bag)
	_hand = Look.add(self, "paserak_ruka", Vector3.ZERO, 0.0, 1.15)
	Look.paint(_hand, Ui.PLAYER[player], 0.3)
	_hand.visible = false
	_build_frame()


func _build_frame() -> void:
	_frame = Look.add(self, "paserak_ram")
	# Rentgen patří tomu, kdo hledá.
	Look.paint(_frame, Ui.PLAYER[1 - smuggler], 0.4)
	_scan = Shapes.add(_frame, Shapes.box(Vector3(1.28, 0.05, 0.05)), Color("9dfff2"), Vector3(0, 0.7, -0.05), Vector3.ZERO, 3.0)
	for side in 2:
		_beacons.append(Shapes.add(_frame, Shapes.ball(0.13), Color.WHITE, Vector3((side * 2 - 1) * 0.6, 1.8, 0)))
	for spec: Array in [["ticho", "33504e", 0.0], ["hleda", "49e8d8", 1.2], ["nalez", "ff2a24", 2.0], ["nic", "58e06a", 1.2]]:
		_lights[spec[0]] = Shapes.material(Color(spec[1]), spec[2])
	_glow = OmniLight3D.new()
	_glow.position = Vector3(0, 0.8, 1.5)
	_glow.omni_range = 3.6
	_glow.light_specular = 0.2
	_glow.light_energy = 0.0
	_frame.add_child(_glow)
	_frame.visible = false


static func at(bag: int) -> Vector3:
	return Vector3((bag - 1) * STEP, TOP, 0)


## Nad kterou taškou je ruka, −1 nikde.
func hand_at() -> int:
	return _hand_bag


## U které tašky stojí rentgen, −1 nikde.
func frame_at() -> int:
	return _frame_bag


## Ve které tašce je vidět zboží, −1 zatím v žádné.
func shown_goods() -> int:
	return _goods_bag


## time je čas od začátku rentgenu, záporný mimo něj.
func show_state(view: Dictionary, time: float) -> void:
	_time = time
	_point_at(view.pointed[smuggler] if view.has("pointed") else -1)
	if time < 0.0:
		_clear()
		return
	_pack(view)
	var searched: int = view.searched[1 - smuggler]
	var hidden: int = view.hidden[smuggler]
	_found = searched == hidden
	_frame_bag = searched
	_goods_bag = hidden if time >= Logic.REVEAL else -1
	_see_through(searched if time >= GLASS and not _leaving else -1)
	_place_frame()
	_place_contents(searched, hidden)


## Po poslední kontrole rentgen odjede, ať nestojí před vítězem ani před klecí.
func pull_up(at_once: bool) -> void:
	if not _leaving:
		_leaving = true
		_lift = 1.0 if at_once else 0.0


func _point_at(bag: int) -> void:
	_hand_bag = bag
	_hand.visible = bag >= 0


func _clear() -> void:
	if _round == -1:
		return
	_round = -1
	_frame_bag = -1
	_goods_bag = -1
	_frame.visible = false
	_see_through(-1)
	_goods.queue_free()
	_junk.queue_free()


## Připraví zboží a veteš. Dělá se až s rentgenem, dřív by scéna neměla co prozradit.
func _pack(view: Dictionary) -> void:
	if _round == view.round:
		return
	_clear()
	_round = view.round
	_goods = _thing(GOODS[Logic.GOODS[_round]], 0.72)
	_junk = _thing(JUNK[(_round * 2 + smuggler) % JUNK.size()], 0.6)
	_paint_ray(_junk, Color("ffb04a"), 0.3)


## Model vycentrovaný na počátek a zmenšený na danou velikost.
func _thing(model: String, size: float) -> Node3D:
	var pivot := Node3D.new()
	add_child(pivot)
	var body := Look.add(pivot, model)
	var room := AABB()
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var place := m.transform
		var up := m.get_parent()
		while up != body and up is Node3D:
			place = (up as Node3D).transform * place
			up = up.get_parent()
		var part := place * m.get_aabb()
		room = part if room.size == Vector3.ZERO else room.merge(part)
	var fit := size / maxf(room.size.x, maxf(room.size.y, room.size.z))
	body.scale = Vector3.ONE * fit
	body.position = -room.get_center() * fit
	return pivot


func _see_through(bag: int) -> void:
	if bag == _glass_bag:
		return
	if _glass_bag >= 0:
		_paint_ray(_bags[_glass_bag], Color.BLACK, -1.0)
	_glass_bag = bag
	if bag >= 0:
		_paint_ray(_bags[bag], Color("2fd6cc"), 0.07)


## Rentgenový vzhled, fill < 0 vrátí původní.
func _paint_ray(node: Node3D, tint: Color, fill: float) -> void:
	var m: ShaderMaterial = null
	if fill >= 0.0:
		m = _rays.get(tint)
		if m == null:
			m = ShaderMaterial.new()
			m.shader = load("res://minihry/paserak/rentgen.gdshader")
			m.set_shader_parameter("tint", tint)
			m.set_shader_parameter("fill", fill)
			_rays[tint] = m
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = m


func _place_frame() -> void:
	_frame.visible = _frame_bag >= 0 and _lift < 1.0
	if _frame_bag < 0:
		return
	var t := clampf(_time / DOWN, 0.0, 1.0)
	var bounce := absf(sin((_time - DOWN) * 14.0)) * 0.12 * exp(-(_time - DOWN) * 6.0) if _time > DOWN else 0.0
	_frame.position = at(_frame_bag) + Vector3(0, 6.0 * (1.0 - t * t) + bounce + 7.0 * _lift * _lift, 0)
	_scan.visible = _time > DOWN and _time < Logic.REVEAL
	_scan.position.y = 0.72 - 0.62 * cos((_time - DOWN) * 7.0)
	var state := "ticho"
	var blink := fmod(_age, 0.36) < 0.2
	if _time >= Logic.REVEAL:
		state = ("nalez" if blink else "ticho") if _found else "nic"
	elif _time > DOWN:
		state = "hleda"
	for b in _beacons:
		b.material_override = _lights[state]
	_glow.light_color = {ticho = Color("ff2a24"), hleda = Color("49e8d8"), nalez = Color("ff2a24"), nic = Color("58e06a")}[state]
	_glow.light_energy = {ticho = 0.0, hleda = 0.5, nalez = 1.6, nic = 0.4}[state]


func _place_contents(searched: int, hidden: int) -> void:
	var grown := clampf((_time - Logic.REVEAL + 0.25) / 0.35, 0.0, 1.0)
	grown = grown * (2.0 - grown)
	_junk.visible = searched >= 0 and not _found and grown > 0.0
	if searched >= 0:
		_junk.position = at(searched) + Vector3(0, 0.46, 0)
	_junk.scale = Vector3.ONE * maxf(grown, 0.01)
	if _leaving:
		_junk.visible = false
	if _found and not _leaving:
		# Nalezené zboží zůstane v průsvitné tašce, propašované z ní vyskočí.
		_goods.visible = grown > 0.0
		_goods.position = at(hidden) + Vector3(0, 0.46, 0.1)
		_goods.scale = Vector3.ONE * maxf(grown, 0.01) * 1.1
		return
	var t := clampf((_time - JUMP) / 0.5, 0.0, 1.0)
	_goods.visible = t > 0.0
	_goods.position = at(hidden) + Vector3(0, 0.6 + 1.05 * t + 0.5 * sin(t * PI), 0.25)
	_goods.scale = Vector3.ONE * lerpf(0.4, 1.35, t)


func _process(delta: float) -> void:
	_age += delta
	if _leaving:
		_lift = minf(1.0, _lift + delta / 0.7)
	for i in 3:
		wobble[i] = maxf(0.0, wobble[i] - delta)
		_bags[i].rotation.z = sin(_age * 34.0) * 0.07 * minf(1.0, wobble[i] * 4.0)
	if _hand_bag >= 0:
		_hand.position = at(_hand_bag) + Vector3(0, 1.32 + 0.1 * sin(_age * 5.0), 0.25)
		# Pod rentgenem by ruka překážela.
		_hand.visible = _frame_bag != _hand_bag and _goods_bag != _hand_bag
	if _round >= 0:
		_goods.rotation.y = sin(_age * 1.8) * 0.5
		_junk.rotation.y = sin(_age * 1.5) * 0.4
