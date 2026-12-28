class_name TanecekDancer
extends Node3D
## Jeden tanečník: figurka, šipka nad hlavou a čtyři krokové šipky na čele pódia pod ním.
## Postoj se počítá jen z pohledu, takže po výpadku naskočí rovnou v tom, co právě tančí.

const Logic := preload("res://minihry/tanecek/logic.gd")
const SIZE := 1.5
const HOME := 3.0
const WAYS: Array[String] = ["vlevo", "nahoru", "dolu", "vpravo"]
const STEP := 1.05
const JUMP := 1.15
const RED := Color("e02a24")
const MATCH := Color("4fae2c")

var player: int
var pawn: Pawn
var _home: Vector3
var _sign: Node3D
var _arrow: Node3D
var _tiles := {}
var _bars := {}
var _looks := {}
var _pose := ""


func _init(number: int, figure: Pawn) -> void:
	player = number
	pawn = figure
	_home = Vector3(-HOME if player == 0 else HOME, TanecekYard.STAGE, 0.15)
	pawn.position = _home
	_sign = Node3D.new()
	add_child(_sign)
	_sign.visible = false
	# Tmavý okraj drží šipku čitelnou před kazeťákem i před stromem.
	Look.paint(Look.add(_sign, "tanecek_sipka", Vector3(0, 0, -0.12), 0.0, 1.24), Color("2a1f2c"))
	_arrow = Look.add(_sign, "tanecek_sipka")
	for i in WAYS.size():
		var at := Vector3(_home.x - 1.62 + 1.08 * i, 0.46, 2.1)
		var tile := Look.add(self, "tanecek_sipka", at, 0.0, 0.56)
		tile.scale.z = 0.4
		tile.rotation.z = TanecekYard.TURN[WAYS[i]]
		_tiles[WAYS[i]] = tile
		var bar := Shapes.add(self, Shapes.box(Vector3(0.78, 0.09, 0.04)), RED, at + Vector3(0, 0, 0.09), Vector3(0, 0, PI / 4.0), 0.4)
		bar.visible = false
		_bars[WAYS[i]] = bar
		_looks[WAYS[i]] = ""


# --- Co je vidět ---

func sign_shown() -> bool:
	return _sign.visible


## Směr, který na pódiu svítí, prázdný před odhalením.
func lit() -> String:
	return _with("krok")


## Minulý krok, který se nesmí opakovat.
func used() -> String:
	return _with("minule")


func _with(look: String) -> String:
	for w in WAYS:
		if _looks[w] == look:
			return w
	return ""


func show_view(view: Dictionary) -> void:
	var step := _step_of(view)
	for w in WAYS:
		var look := "volno"
		if view.has("moves") and w == step:
			look = "spolu" if view.history[-1] else "krok"
		elif view.phase != "priprava" and w == view.ban:
			look = "zakaz"
		elif view.last[player] == w:
			look = "minule"
		_dress(w, look)
	_sign.visible = step != "" and view.phase == "ukazka"
	if _sign.visible:
		_sign.rotation.z = TanecekYard.TURN[step]
		Look.paint(_arrow, MATCH if view.history[-1] else Ui.PLAYER[player], 0.12)


func _step_of(view: Dictionary) -> String:
	return view.moves[player] if view.has("moves") else ""


func _dress(w: String, look: String) -> void:
	if _looks[w] == look or (look == "spolu" and _looks[w] == "krok"):
		return
	_looks[w] = "krok" if look == "spolu" else look
	var tint := Color("f4e6c4")
	match look:
		"krok": tint = Ui.PLAYER[player]
		"spolu": tint = MATCH
		"zakaz": tint = Color("6a3a38")
		"minule": tint = Color("4c5a54")
	Look.paint(_tiles[w], tint, 0.45 if look in ["krok", "spolu"] else (0.12 if look == "volno" else 0.0))
	_bars[w].visible = look == "zakaz"


# --- Tanec ---

## Kde má figurka podle pohledu být.
func pose_at(view: Dictionary) -> Vector3:
	var at := _home
	match view.phase:
		"doba":
			# Z minulého kroku zpátky na místo, potom se jen pohupuje.
			at.x += _side(view.last[player]) * STEP * (1.0 - smoothstep(0.0, 0.4, view.since))
			at.y += 0.13 * absf(sin(PI * view.since / Logic.PULSE))
		"ukazka":
			var t := _shown_for(view)
			var step := _step_of(view)
			at.x += _side(step) * STEP * smoothstep(0.0, 0.2, t)
			if step == "nahoru":
				at.y += JUMP * sin(PI * clampf(t / 0.7, 0.0, 1.0))
			elif step in ["vlevo", "vpravo"]:
				at.y += 0.3 * sin(PI * clampf(t / 0.2, 0.0, 1.0))
	return at


func _shown_for(view: Dictionary) -> float:
	return view.since - Logic.BEAT - Logic.GRACE


func _side(way: String) -> float:
	return {vlevo = -1.0, vpravo = 1.0}.get(way, 0.0)


func dance(view: Dictionary, delta: float) -> void:
	pawn.position = Smooth.vec(pawn.position, pose_at(view), 40.0, delta)
	var step := _step_of(view) if view.phase == "ukazka" else ""
	var t := clampf(_shown_for(view) / 0.2, 0.0, 1.0)
	var low := t if step == "dolu" else 0.0
	pawn.scale = Smooth.vec(pawn.scale, SIZE * Vector3(1.0 + 0.24 * low, 1.0 - 0.42 * low, 1.0 + 0.24 * low), 25.0, delta)
	if view.phase in ["doba", "ukazka"]:
		var beat := sin(PI * view.since / Logic.PULSE + PI / 2.0)
		pawn.sway(0.09 * beat if step == "" else -_side(step) * 0.38 * t)
		_wave(view, step)
	elif view.phase == "priprava":
		pawn.sway(0.0)
	var bump := 1.0 + 0.18 * sin(clampf(_shown_for(view) / 0.35, 0.0, 1.0) * PI)
	_sign.position = pawn.position + Vector3(0, 2.6 if step != "dolu" else 1.95, 0.25)
	_sign.scale = Vector3.ONE * 0.92 * smoothstep(0.0, 0.12, _shown_for(view)) * bump


## Ruce: v kroku podle směru, jinak jen do rytmu.
func _wave(view: Dictionary, step: String) -> void:
	var pose: String = {nahoru = "nahoru", dolu = "dolu", vlevo = "stranou", vpravo = "stranou"}.get(step, "")
	if view.phase == "doba":
		pose = "vpred" if int(view.since / Logic.PULSE) % 2 == 0 else "klid"
	if pose == "":
		pose = "klid"
	if pose != _pose:
		_pose = pose
		pawn.reach(pose, 0.12)
