class_name OhnostrojStand
extends Node3D
## Stanoviště jednoho hráče: figurka u odpalovače, doutnák, který zmizí v domečku, a raketa v lahvi.
## Všechno se počítá z pohledu, takže scéna otevřená uprostřed stojí rovnou správně.

const Logic := preload("res://minihry/ohnostroj/logic.gd")
const SIZE := 1.5
## Kdy po výsledku raketa bouchne.
const BLAST := 0.75
const ROCKET := Vector3(2.75, 0.32, -0.75)
const BOX := Vector3(4.7, 0, 1.5)
const HOUSE := Vector3(1.95, 0, 1.0)
const SKY := Vector3(0.95, 7.0, -3.6)
const UP := 0.42
const DOWN := 0.12

var player: int
var pawn: Pawn
var rocket: Node3D

var _side: float
var _lever: Node3D
var _spark: Node3D
var _path := PackedVector3Array()
var _burned := 0.0
var _pressed := false


func _init(number: int, figure: Pawn) -> void:
	player = number
	pawn = figure
	_side = -1.0 if player == 0 else 1.0
	pawn.position = _at(Vector3(4.7, 0, 0.4))
	pawn.rotation.y = -_side * 0.12
	Look.add(self, "ohnostroj_odpalovac", _at(BOX), 0.0, 0.95)
	_lever = Look.add(self, "ohnostroj_paka", _at(BOX) + Vector3(0, UP, 0), 0.0, 0.8)
	Look.paint(_lever, Ui.PLAYER[player], 0.15)
	Look.add(self, "ohnostroj_bedna", _at(Vector3(ROCKET.x, 0, ROCKET.z)), 0.0, 1.15)
	Look.add(self, "ohnostroj_tunel", _at(HOUSE), _side * 1.05, 1.0)
	rocket = Look.add(self, "ohnostroj_raketa", _at(ROCKET), 0.0, 1.0)
	Look.paint(rocket, Ui.PLAYER[player], 0.12)
	_build_fuse()


func _at(v: Vector3) -> Vector3:
	return Vector3(v.x * _side, v.y, v.z)


func _build_fuse() -> void:
	for i in 25:
		var t := i / 24.0
		_path.append(_at(Vector3(lerpf(BOX.x - 0.42, HOUSE.x + 0.12, t), 0.07, lerpf(BOX.z, HOUSE.z + 0.08, t) + sin(t * TAU) * 0.26 * (1.0 - t * 0.5))))
	var cord := Tubes.new(Shapes.material(Color("d9d2a0")))
	cord.line(_path, 0.045)
	# Od domečku k raketě už jen kousek, jiskra tam není vidět.
	cord.line(PackedVector3Array([_at(Vector3(HOUSE.x + 0.1, 0.07, HOUSE.z - 0.45)), _at(Vector3(2.35, 0.07, 0.1)), _at(Vector3(ROCKET.x, 0.07, -0.2))]), 0.045)
	cord.finish()
	add_child(cord)
	_spark = Node3D.new()
	add_child(_spark)
	Shapes.add(_spark, Shapes.ball(0.11), Color("fff0b0"), Vector3.ZERO, Vector3.ZERO, 5.0)
	var glow := OmniLight3D.new()
	glow.light_color = Color("ffb040")
	glow.light_energy = 2.4
	glow.omni_range = 2.6
	glow.position.y = 0.3
	_spark.add_child(glow)
	var fizz := Look.smoke(0.13, 18, 0.45, Color(2.6, 1.7, 0.5, 0.95))
	_spark.add_child(fizz)
	_spark.visible = false


# --- Co je vidět ---

func pressed() -> bool:
	return _pressed


## Kolik doutnáku už shořelo, než zmizel v domečku.
func burned() -> float:
	return _burned


func show_view(view: Dictionary, first: bool) -> void:
	_pressed = view.phase in ["drzeni", "hori"] and view.holding[player]
	_burned = 0.0
	if view.phase == "hori":
		_burned = clampf(view.clock / Logic.CLOCK_SECONDS, 0.0, 1.0) if view.clock >= 0.0 else 1.0
	elif view.phase != "drzeni":
		_burned = 1.0
	_spark.visible = view.phase == "hori" and _burned < 1.0
	var at := _burned * (_path.size() - 1)
	var i := mini(int(at), _path.size() - 2)
	_spark.position = _path[i].lerp(_path[i + 1], at - i) + Vector3(0, 0.06, 0)
	if view.phase != "konec":
		pawn.reach("vpred" if _pressed else "klid", 0.01 if first else 0.14)
	if first:
		_lever.position.y = _lever_height()


func _lever_height() -> float:
	return DOWN if _pressed else UP


func move(delta: float) -> void:
	_lever.position.y = Smooth.num(_lever.position.y, _lever_height(), 22.0, delta)


## Raketa tak dlouho po výsledku. Záporný čas znamená, že ještě stojí v lahvi.
func fly(since: float, good: bool) -> void:
	rocket.visible = since < BLAST
	var home := _at(ROCKET)
	if since <= 0.0:
		rocket.position = home
		rocket.rotation = Vector3.ZERO
		return
	var t := clampf(since / BLAST, 0.0, 1.0)
	if good:
		var goal := _at(SKY)
		rocket.position = Vector3(lerpf(home.x, goal.x, t * t), lerpf(home.y, goal.y, t * t), lerpf(home.z, goal.z, t * t))
		rocket.rotation = Vector3(0, 0, _side * 0.16 * t)
		return
	# Škytne, převáží se a po hlavě do kontejneru.
	var goal := OhnostrojPit.BANG
	rocket.position = home.lerp(goal, t * t) + Vector3(sin(since * 40.0) * 0.06, sin(t * PI) * 1.5, 0)
	rocket.rotation = Vector3(0, 0, _side * PI * 0.92 * smoothstep(0.15, 0.95, t))
