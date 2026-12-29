class_name KocourBot
extends MinigameBot
## Robot pro měření vyváženosti a pro snímky. skill 0 až 1 je postřeh, přesnost a rozvaha.
## Jako kocour ví jen to, co je na obrazovce PC, jako myš se řídí plánkem na telefonu.

static var _navs := {}


var _late: Array = []
var _goal := Vector2.INF
var _goal_age := 0.0
var _heard := 0
var _bites := {}
var _last_seen := Vector2.ZERO
var _wobble := 0.0


func _init(player := 0, skill := 0.6, seed := 0) -> void:
	super(player, skill, seed)
	for role in ["kocour", "mys"]:
		if not _navs.has(role):
			_navs[role] = KocourFlat.nav(role)


## Volá se 10× za sekundu, vrátí vstupy k odeslání.
func play(pc: Dictionary, phone: Dictionary) -> Array:
	_late.append([pc, phone])
	if _late.size() > 1 + roundi((1.0 - _skill) * 4.0):
		_late.pop_front()
	if pc.phase != "hra":
		_goal = Vector2.INF
		_late.clear()
		return [{x = 0.0, y = 0.0, live = true}]
	_goal_age += 0.1
	_wobble = lerpf(_wobble, _rng.randfn() * (1.0 - _skill) * 1.1, 0.3)
	return _mouse(_late[0][1], phone) if pc.mouse_player == me else _cat(_late[0][0], pc)


func _go(from: Vector2, to: Vector2, role: String) -> Dictionary:
	var nav: AStarGrid2D = _navs[role]
	var path := nav.get_point_path(_free(nav, from), _free(nav, to), true)
	var next := to if path.size() < 3 else path[2]
	var way := (next - from).normalized().rotated(_wobble)
	return {x = way.x, y = way.y, live = true}


## Nejbližší průchozí políčko.
static func _free(nav: AStarGrid2D, at: Vector2) -> Vector2i:
	var c := KocourFlat.cell(at)
	if not nav.is_point_solid(c):
		return c
	var best := c
	var gap := INF
	for x in range(-3, 4):
		for y in range(-3, 4):
			var one := c + Vector2i(x, y)
			if nav.is_in_boundsv(one) and not nav.is_point_solid(one) and nav.get_point_position(one).distance_to(at) < gap:
				gap = nav.get_point_position(one).distance_to(at)
				best = one
	return best


func _mouse(v: Dictionary, now: Dictionary) -> Array:
	if not v.has("map") or not now.has("map") or now.map.down:
		return [{x = 0.0, y = 0.0, live = true}]
	var map: Dictionary = v.map
	var at: Vector2 = now.map.me
	var danger: float = map.cat.distance_to(at)
	var hunted: bool = map.seen or danger < 1.9 + _skill
	if hunted and danger < 3.6 and _rng.randf() < 0.35 + 0.65 * _skill:
		var out: Array = [_go(at, _shelter(at, map.cat), "mys")]
		if map.seen and danger < 2.6 and now.charge >= 1.0 and _rng.randf() < _skill:
			out.append({fire = true})
		return out
	# Pod nábytkem počká, až kocour odejde.
	if KocourFlat.covered(at) and danger < 2.0 and _rng.randf() < _skill:
		return [{x = 0.0, y = 0.0, live = true}]
	return [_go(at, _best_cheese(at, map), "mys")]


func _shelter(at: Vector2, cat: Vector2) -> Vector2:
	var best := at
	var worth := -INF
	var places: Array = KocourFlat.LOW.map(func(r: Rect2) -> Vector2: return r.get_center()) + KocourFlat.WALL_HOLES
	for p: Vector2 in places:
		var value := p.distance_to(cat) * 0.9 - p.distance_to(at) * 1.3
		# Cesta kolem kocoura není cesta.
		if (p - at).normalized().dot((cat - at).normalized()) > 0.6:
			value -= 4.0
		if value > worth:
			worth = value
			best = p
	return best


func _best_cheese(at: Vector2, map: Dictionary) -> Vector2:
	var best := at
	var worth := -INF
	for c: Vector2 in map.cheeses:
		var value := -c.distance_to(at) + minf(c.distance_to(map.cat), 5.0) * 1.2 * _skill
		if c == _goal:
			value += 1.0
		if value > worth:
			worth = value
			best = c
	_goal = best
	return best


func _cat(v: Dictionary, now: Dictionary) -> Array:
	var at: Vector2 = now.cat.pos
	if v.mouse != null:
		var target: Vector2 = v.mouse.pos + v.mouse.facing * v.mouse.speed * 0.2 * _skill
		_goal = target
		_goal_age = 0.0
		var way := target - at
		var out: Array = [_go(at, target, "kocour")]
		if way.length() < 2.9 and absf(now.cat.facing.angle_to(way)) < 0.25 + 0.3 * (1.0 - _skill) and _rng.randf() < 0.3 + 0.5 * _skill:
			out.append({fire = true})
		return out
	_listen(v)
	if _goal == Vector2.INF or _goal_age > 3.5 or at.distance_to(_goal) < 0.7:
		var cheeses: Array = v.cheeses.filter(func(c: Dictionary) -> bool: return c.pos.distance_to(at) > 1.0)
		if not cheeses.is_empty():
			_goal = cheeses[_rng.randi() % cheeses.size()].pos
		_goal_age = 0.0
	return [_go(at, _goal, "kocour")]


## Hluk a hýbající se sýr prozradí místo. Horší hráč si jich často nevšimne.
func _listen(v: Dictionary) -> void:
	if v.noises != _heard:
		_heard = v.noises
		if _rng.randf() < _skill:
			_goal = v.noise_at
			_goal_age = 0.0
	for c: Dictionary in v.cheeses:
		if c.bite > _bites.get(c.id, 0.0):
			_bites[c.id] = c.bite
			if _rng.randf() < _skill * 0.4:
				_goal = c.pos
				_goal_age = 0.0


## Pro hru jednoho.
func act(phone: Dictionary, pc: Dictionary) -> Array:
	return play(pc, phone)
