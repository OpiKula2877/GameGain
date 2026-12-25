class_name HillGeometry
## Tvar kopce: spirála se 3 otáčkami a terasovitý terén pod ní.

const TURNS := 3.0
const R_BOTTOM := 10.0
const R_TOP := 1.5
const HEIGHT := 8.0
const PATH_HALF := 0.85


static func at(t: float) -> Vector3:
	var a := TAU * TURNS * t
	var r := lerpf(R_BOTTOM, R_TOP, t)
	return Vector3(cos(a) * r, HEIGHT * t, sin(a) * r)


## Středy políček se stejným rozestupem podél cesty.
static func points(length: int) -> PackedVector3Array:
	const SAMPLES := 4000
	var lengths := PackedFloat32Array([0.0])
	var last := at(0.0)
	for i in range(1, SAMPLES + 1):
		var p := at(i / float(SAMPLES))
		lengths.append(lengths[i - 1] + last.distance_to(p))
		last = p
	var out := PackedVector3Array()
	var j := 0
	for i in length + 1:
		var want := lengths[SAMPLES] * i / length
		while j < SAMPLES and lengths[j] < want:
			j += 1
		out.append(at(1.0 if i == length else j / float(SAMPLES)))
	return out


## Výška terénu v úhlu a vzdálenosti od osy. Pod cestou je rovná terasa.
static func height_at(angle: float, r: float) -> float:
	var turn := fposmod(angle, TAU) / TAU
	var lowest := _ring(turn)
	if r >= lowest.x:
		# Svah pod první otáčkou končí na louce, čím výš, tím je delší.
		var edge := lowest.x + PATH_HALF
		return lerpf(lowest.y, 0.0, smoothstep(edge, edge + 0.5 + lowest.y * 0.235, r))
	var outer := lowest
	for k in range(1, int(TURNS) + 1):
		var inner := _ring(turn + k)
		if r >= inner.x:
			var gap := outer.x - inner.x
			var flat := minf(PATH_HALF, gap * 0.45)
			return lerpf(inner.y, outer.y, smoothstep(inner.x + flat, outer.x - flat, r))
		outer = inner
	return HEIGHT


## Poloměr a výška závitu.
static func _ring(turns: float) -> Vector2:
	var t := clampf(turns / TURNS, 0.0, 1.0)
	return Vector2(lerpf(R_BOTTOM, R_TOP, t), HEIGHT * t)


## Vzdálenost od středu nejbližší cesty.
static func path_distance(angle: float, r: float) -> float:
	var turn := fposmod(angle, TAU) / TAU
	var best := 99.0
	for k in int(TURNS) + 1:
		if turn + k <= TURNS:
			best = minf(best, absf(_ring(turn + k).x - r))
	return best
