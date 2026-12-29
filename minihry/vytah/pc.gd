extends SceneScreen
## Panelák v řezu. Kamera jede s kabinou, patra s podivnými sousedy ubíhají a cíl svítí zeleně.

const SIZE := 1.45
const AHEAD := 2.7

var _view := {}
var _house: LiftHouse
var _cab: Node3D
var _rope: MeshInstance3D
var _number: Label3D
var _over := false


func _build() -> void:
	look(Vector3(0, AHEAD + 0.6, 13.6), Vector3(0, AHEAD, 0))
	Look.add_night(world, 0.004)
	_house = LiftHouse.new()
	world.add_child(_house)
	Look.plate(world, "trava", Vector2(60, 40), 0.4, Color("5d6f56")).position.y = -0.25
	Look.add(world, "panelak_velky", Vector3(-17, -0.25, -14), 0.35, 1.6)
	Look.add(world, "panelak_velky", Vector3(17, -0.25, -14), -0.35, 1.6)
	_cab = Look.add(world, "vytah_kabina", Vector3(0, 0, 0.1))
	_rope = Shapes.add(world, Shapes.cone(0.05, 0.05, 1.0), Color("2a2833"))
	_number = text3d(_cab, Vector3(0, 2.95, 0.9), 0.42, Ui.GOLD)
	_number.outline_size = 30
	_number.outline_modulate = Ui.NIGHT
	_number.font = load("res://ui/pisma/Bungee-Regular.ttf")
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 2.0, 1.0)
	glow.light_color = Color("ffe0a0")
	glow.light_energy = 1.6
	glow.omni_range = 3.2
	_cab.add_child(glow)


func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	_view = view
	if first:
		_house.settle(_random, view.target)
		var y: float = view.target * LiftHouse.FLOOR + 0.03
		crowd([Vector3(-2.4, y, 0.3), Vector3(-4.1, y, 0.0), Vector3(2.4, y, 0.3), Vector3(4.1, y, 0.0)], 0.0, 1.35)
		actor(view.player, Vector3(0, 0.02, 0.1), 0.0, SIZE, _cab)
		corner(view.player, "")
		title("Výtah do %d. patra" % view.target)
		_ride(1000.0)
	clock(view.left if view.phase == "hra" else -1.0, 14.0)
	countdown(view.left if view.phase == "priprava" else 0.0, "DRŽ!")
	if news("braking", view.phase == "hra" and view.speed > 0.0 and _slowing(view)):
		Look.burst(world, _cab.position + Vector3(0, 2.9, 0.6), [Color("fff1cf"), Color("ffb03a")] as Array[Color], 26, 3.0, 0.07, true, 0.5)
	if view.phase in ["vysledek", "konec"] and not _over:
		_over = true
		_arrive()


## Brzdí, když od minula zpomalil.
func _slowing(view: Dictionary) -> bool:
	var slower: bool = view.speed < _seen.get("speed", 0.0)
	_seen.speed = view.speed
	return slower


func _arrive() -> void:
	var points: int = _view.points
	var off := roundi(_view.error * 100.0)
	var under: bool = _view.height < _view.target
	if points > 0:
		present({points = points}, "Přesně! Jen %d cm." % off if points == 3 else "%d cm vedle. Ještě projde." % off)
	elif _view.height <= 0.01:
		present({points = 0}, "Výtah se nikam nechystal.")
	else:
		present({points = 0}, "O %s m %s." % [String.num(_view.error, 1).replace(".", ","), "níž" if under else "výš"])
		pawns[0].squash(0.8)
	shake(0.25)
	travel(_eye_from + Vector3(0, -0.4, -3.4), _eye_to + Vector3(0, -0.5, 0), 0.9)


func _ride(delta: float) -> void:
	var y: float = _view.height * LiftHouse.FLOOR
	_cab.position.y = y
	var top := LiftHouse.FLOORS * LiftHouse.FLOOR
	_rope.position = Vector3(0, (y + 3.0 + top) / 2.0, 0.1)
	_rope.scale.y = maxf(0.1, top - y - 3.0)
	_number.text = str(roundi(_view.height))
	if not _over:
		var eye := Smooth.num(_eye_to.y, y + AHEAD, 9.0, delta)
		look(Vector3(0, eye + 0.6, 13.6), Vector3(0, eye, 0))


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	_ride(delta)
	_house.pulse(_age)
	if not _over:
		pawns[0].sway(sin(_age * 13.0) * 0.03 * _view.speed)
