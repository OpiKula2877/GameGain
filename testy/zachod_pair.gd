class_name ZachodPair
extends RefCounted
## Simulovaná dvojice: navigátor po chvilkách říká jeden z osmi směrů, chodec ho slyší se zpožděním
## a vyhýbá se tomu, co sám vidí v kruhu světla. skill 0 až 1, záporný bloudí naslepo.

## Kolik chodci zbývá od okraje postavy, než před překážkou uhne nebo zpomalí.
const CAREFUL := 0.34

var _skill: float
var _rng := RandomNumberGenerator.new()
var _talk := 0.6
## [{at = kdy se to stihne říct, way = kam}]
var _said: Array[Dictionary] = []
var _way := Vector2.ZERO
var _late: Array[Dictionary] = []
var _act := 0.0
var _clock := 0.0
var _frame := 0


func _init(skill: float, seed: int) -> void:
	_skill = skill
	_rng.seed = seed * 41 + 3


## Vstup chodce, prázdný slovník = beze změny.
func play(g: Minigame, delta: float) -> Dictionary:
	if g.phase != "hra":
		return {}
	_clock += delta
	_talk -= delta
	_act -= delta
	if _skill < 0.0:
		if _act > 0.0:
			return {}
		_act = _rng.randf_range(0.3, 1.2)
		var blind := Vector2.from_angle(_rng.randf() * TAU)
		return {x = blind.x, y = blind.y}
	_frame += 1
	_late.append({pos = g.pos, vel = g._vel, view = g.view_for(Minigame.PC) if _late.is_empty() or _frame % 3 == 0 else _late.back().view})
	if _late.size() > 1 + roundi(lerpf(0.4, 0.18, _skill) / delta):
		_late.pop_front()
	if _talk <= 0.0:
		_talk = lerpf(1.0, 0.5, _skill) * _rng.randf_range(0.7, 1.4)
		_said.append({at = _clock + lerpf(0.95, 0.4, _skill), way = _advice(g)})
	while not _said.is_empty() and _said[0].at <= _clock:
		_way = _said.pop_front().way
	if _act > 0.0:
		return {}
	_act = 0.08
	var go := _careful(_late[0]) * lerpf(0.62, 0.95, _skill)
	return {x = go.x, y = go.y}


## Navigátor kouká na plán a říká směr k místu kousek dál na cestě.
func _advice(g: Minigame) -> Vector2:
	var route: PackedVector2Array = g.flat.path(g.flat.free_near(g.pos), g.flat.goal)
	if route.size() < 2:
		return (g.flat.goal - g.pos).normalized()
	var ahead := route[mini(3, route.size() - 1)]
	if not g.cat.gone and g.cat.pos.distance_to(g.pos) < 1.6 and _rng.randf() < 0.4 + 0.5 * _skill \
			and (ahead - g.pos).dot(g.cat.pos - g.pos) > 0.0:
		return Vector2.ZERO
	var angle := roundf((ahead - g.pos).angle() / (TAU / 8.0)) * TAU / 8.0
	# Vlevo, vpravo, to je tak těžké.
	if _rng.randf() < lerpf(0.14, 0.01, _skill):
		angle = -angle if _rng.randf() < 0.5 else PI - angle
	return Vector2.from_angle(angle)


## Chodec jde, kam mu říkají, ale do toho, co vidí, nepoleze.
func _careful(seen: Dictionary) -> Vector2:
	if _way == Vector2.ZERO:
		return Vector2.ZERO
	var go := _way
	var solid: Array = seen.view.walls + seen.view.items.map(func(i: Dictionary) -> Rect2: return i.rect if i.kind != "zachod" else Rect2(900, 900, 1, 1))
	for toy: Dictionary in seen.view.toys:
		solid.append(Rect2(toy.pos, Vector2.ZERO).grow(0.17))
	if seen.view.cat != null:
		solid.append(Rect2(seen.view.cat.pos, Vector2.ZERO).grow(0.2))
	for r: Rect2 in solid:
		var near: Vector2 = seen.pos.clamp(r.position, r.end)
		var to := (near - seen.pos).normalized() as Vector2
		# Setrvačnost svého kroku každý zhruba odhadne.
		var gap: float = seen.pos.distance_to(near) - 0.34 - seen.vel.dot(to) * lerpf(0.4, 0.18, _skill) * lerpf(0.6, 1.0, _skill)
		if gap < CAREFUL + 0.45 and go.dot(to) > 0.0 and _rng.randf() < 0.75 + 0.25 * _skill:
			# Složka do překážky zmizí tím víc, čím je blíž.
			go -= to * go.dot(to) * clampf(1.0 - (gap - CAREFUL) / 0.45, 0.0, 1.15)
			# Čelem k věci se musí uhnout stranou.
			if go.length() < 0.3:
				go += to.orthogonal() * (0.5 if to.orthogonal().dot(_way) >= 0.0 else -0.5)
	return go
