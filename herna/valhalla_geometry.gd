class_name ValhallaGeometry
## Cesta do Valhaly: od mola pět ramen schodiště sem a tam, nakonec přímo vzhůru k bráně.
## Divák stojí na straně +Z. Ramena stoupají, zatáčky jsou rovné podesty.

## Kde rameno končí (x) a jak vysoko. Liché rameno jde doprava, sudé doleva.
const FLIGHTS := [[9.5, 2.3], [-9.0, 4.6], [7.0, 6.9], [-6.0, 9.2]]
const PIER_LEFT := -15.0
const PIER_RIGHT := -9.0
const Z_FIRST := 6.0
const TURN := 1.45
const SPACING := TURN * 2.0
const Y_LANDING := 9.9
const Y_TOP := 12.0
const Z_TOP := -13.55
## Brána stojí za posledním políčkem.
const GATE := Vector3(0, Y_TOP, -16.0)

static var _path: PathLine
## [druh, začátek, konec, střed zatáčky]. Druh: molo, rameno, zatacka, vzhuru.
static var _parts: Array[Array] = []


static func total() -> float:
	return path().total()


static func at(s: float) -> Vector3:
	return path().at(s)


static func heading(s: float) -> Vector3:
	return path().heading(s)


## Osa ramene ve směru Z.
static func row_z(row: int) -> float:
	return Z_FIRST - SPACING * row


static func parts() -> Array[Array]:
	path()
	return _parts


static func part(s: float) -> Array:
	for p in parts():
		if s <= p[2]:
			return p
	return _parts[-1]


static func spots(length: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in length + 1:
		out.append(total() * i / length)
	return out


static func points(length: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for s in spots(length):
		out.append(at(s))
	return out


## Kterým směrem má cesta široký okraj na stánky, pochodně a runy.
static func ledge(s: float) -> Vector3:
	var p := part(s)
	match p[0]:
		"zatacka":
			var out := at(s) - (p[3] as Vector3)
			return Vector3(out.x, 0, out.z).normalized()
		"vzhuru":
			return Vector3.RIGHT
	return Vector3.FORWARD


static func path() -> PathLine:
	if _path:
		return _path
	var line := PathLine.new(Vector3(PIER_LEFT, 0, Z_FIRST))
	line.straight(Vector3(PIER_RIGHT, 0, Z_FIRST))
	_close("molo", line)
	for row in FLIGHTS.size():
		var x: float = FLIGHTS[row][0]
		var z := row_z(row)
		line.straight(Vector3(x, FLIGHTS[row][1], z))
		_close("rameno", line)
		var turn := PI if row % 2 == 0 else -PI
		line.arc(Vector2(x, z - TURN), TURN, PI / 2, PI / 2 - turn)
		_close("zatacka", line, Vector3(x, 0, z - TURN))
	var z := row_z(FLIGHTS.size())
	line.straight(Vector3(-TURN, Y_LANDING, z))
	_close("rameno", line)
	line.arc(Vector2(-TURN, z - TURN), TURN, PI / 2, 0.0)
	_close("podesta", line)
	line.straight(Vector3(0, Y_TOP, Z_TOP + 0.7))
	line.straight(Vector3(0, Y_TOP, Z_TOP))
	_close("vzhuru", line)
	_path = line
	return _path


static func _close(kind: String, line: PathLine, middle := Vector3.ZERO) -> void:
	_parts.append([kind, _parts[-1][2] if not _parts.is_empty() else 0.0, line.total(), middle])
