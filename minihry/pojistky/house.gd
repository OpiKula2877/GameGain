class_name PojistkyHouse
extends Node3D
## Panelák bez proudu. Každé patro má pět oken, která se po opravě rozblikají a rozsvítí jedno po druhém.

const FLOORS := 3
const COLUMNS := 5
const WALLS: Array[Color] = [Color("ffc56b"), Color("ffab5e"), Color("ffd98a"), Color("ff9d7a"), Color("f7d37a")]
const CURTAINS: Array[Color] = [Color("d8453f"), Color("4fae9b"), Color("8a5ec9"), Color("e8842a"), Color("3f7fd0")]
const DARK := Color("141a36")
## Co je za kterým oknem: [model, místo proti středu okna, natočení, velikost].
const INSIDE := {1: ["okna_soused", Vector3(0, -0.52, -0.2), 0.0, 0.9], 3: ["kaktus", Vector3(0.36, -0.52, -0.1), 0.4, 0.5],
		5: ["kaktus", Vector3(-0.3, -0.52, -0.1), 0.0, 0.45], 7: ["stehovani_pani", Vector3(0, -0.98, -0.32), 0.0, 1.0],
		8: ["trpaslik", Vector3(0.1, -0.52, -0.12), -0.3, 0.6], 10: ["lucerna", Vector3(0.4, -0.75, -0.3), 0.0, 0.5],
		11: ["okna_soused", Vector3(0, -0.52, -0.2), 0.0, 0.9], 14: ["babka", Vector3(0, -0.9, -0.32), 0.0, 1.0]}
## Okna, kde si zatím svítí svíčkou.
const CANDLES: Array[int] = [0, 2, 6, 9, 12]

var lit := 0

var _walls: Array[MeshInstance3D] = []
var _lamps: Array[Node3D] = []
var _candles := {}
var _glows: Array[OmniLight3D] = []
## Jak dlouho už které patro svítí, záporné je tma.
var _since: Array[float] = [-1.0, -1.0, -1.0]
var _on: Array[bool] = []
var _outage := 0.0
var _age := 0.0
var _bright: Array[StandardMaterial3D] = []
var _dark: StandardMaterial3D


## Střed okna, patro 0 je nejníž.
static func window(floor: int, column: int) -> Vector3:
	return Vector3((column - 2) * 2.4, 3.1 + 1.55 * floor, 0.0)


func _init() -> void:
	Look.add(self, "pojistky_dum")
	_dark = Shapes.material(DARK, 0.25)
	for tint in WALLS:
		_bright.append(Shapes.material(tint, 0.75))
	for floor in FLOORS:
		for column in COLUMNS:
			_furnish(floor * COLUMNS + column, window(floor, column))
		var glow := OmniLight3D.new()
		glow.position = Vector3(0, 3.1 + 1.55 * floor, 2.0)
		glow.light_color = Color("ffbf70")
		glow.omni_range = 7.5
		glow.light_specular = 0.2
		glow.light_energy = 0.0
		add_child(glow)
		_glows.append(glow)


func _furnish(i: int, at: Vector3) -> void:
	_on.append(false)
	var wall := Shapes.add(self, Shapes.box(Vector3(1.5, 1.05, 0.04)), DARK, at + Vector3(0, 0, -0.68))
	wall.material_override = _dark
	_walls.append(wall)
	for side: float in [-1.0, 1.0]:
		Shapes.add(self, Shapes.box(Vector3(0.26, 1.05, 0.05)), CURTAINS[(i * 2 + i / COLUMNS) % CURTAINS.size()], at + Vector3(side * 0.6, 0, -0.2))
	var lamp := Shapes.add(self, Shapes.ball(0.11), Color("fff1c4"), at + Vector3(0, 0.4, -0.4), Vector3.ZERO, 2.4)
	lamp.visible = false
	_lamps.append(lamp)
	if INSIDE.has(i):
		var spec: Array = INSIDE[i]
		Look.shadowless(Look.add(self, spec[0], at + spec[1], spec[2], spec[3]))
	if CANDLES.has(i):
		var candle := Node3D.new()
		candle.position = at + Vector3(-0.15, -0.52, -0.25)
		add_child(candle)
		Shapes.add(candle, Shapes.cone(0.045, 0.04, 0.24), Color("f7ecd3"), Vector3(0, 0.12, 0))
		Shapes.add(candle, Shapes.ball(0.045, 1.8), Color("ffb040"), Vector3(0, 0.31, 0), Vector3.ZERO, 4.0)
		_candles[i] = candle


## Rozsvítí tolik pater odspodu. at_once přeskočí rozblikání, když se scéna staví uprostřed hry.
func light(floors: int, at_once: bool) -> void:
	lit = floors
	for f in FLOORS:
		if f >= floors:
			_since[f] = -1.0
		elif _since[f] < 0.0:
			_since[f] = 10.0 if at_once else 0.0
	if at_once:
		_show()


## Po chybě to celé na chvíli lehne.
func outage(seconds: float) -> void:
	_outage = seconds


func _process(delta: float) -> void:
	_age += delta
	_outage = maxf(0.0, _outage - delta)
	for f in FLOORS:
		if _since[f] >= 0.0:
			_since[f] += delta
	_show()


func _show() -> void:
	for i in _on.size():
		var on := _shines(i)
		if on != _on[i]:
			_on[i] = on
			_walls[i].material_override = _bright[(i * 3 + i / COLUMNS) % _bright.size()] if on else _dark
			_lamps[i].visible = on
			if _candles.has(i):
				_candles[i].visible = not on
	for i: int in _candles:
		_candles[i].get_child(1).scale = Vector3.ONE * (1.0 + 0.18 * sin(_age * 13.0 + i * 2.0))
	for f in FLOORS:
		var shining := 0
		for c in COLUMNS:
			shining += int(_on[f * COLUMNS + c])
		_glows[f].light_energy = 0.75 * shining / COLUMNS


## Okna naskakují zleva a zářivka přitom dvakrát mrkne.
func _shines(i: int) -> bool:
	var t := _since[i / COLUMNS] - 0.09 * (i % COLUMNS)
	if _since[i / COLUMNS] < 0.0 or t < 0.0:
		return false
	if _outage > 0.0:
		return sin(_age * 47.0 + i * 1.7) > 0.5
	return t > 0.36 or fmod(t, 0.18) < 0.08
