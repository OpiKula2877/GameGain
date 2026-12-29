extends Minigame
## Pouťová střelnice. Oba střílejí na stejné terče, kdo dřív trefí, ten má body.
##
## Vstup: {x, y} joystick posouvá zaměřovač, {fire = true} vystřelí.
## Pohled: Rounds.view(), charge (nabití 0 až 1), last (co hráč naposledy trefil, "" vedle), fired (počet ran).
## PC navíc aim, shot_at a targets [{id, kind, pos, way, up}]. Souřadnice jsou metry na průčelí, y nahoru.

const SECONDS := 35.0
const SHOW_SECONDS := 3.2
const RELOAD := 0.8
const AIM_SPEED := 7.0
const LOW := Vector2(-5.6, 1.3)
const HIGH := Vector2(5.6, 4.9)
## Dráha kachen, za okrajem se vracejí druhou stranou.
const LANE := 6.6
const POINTS := {"plechovka": 1, "kachna": 2, "mala": 3, "trpaslik": 5}
const HIT_RADIUS := {"plechovka": 0.36, "kachna": 0.46, "mala": 0.38, "trpaslik": 0.5}
const CAN_SECONDS := 4.0
const DUCK_SECONDS := 3.0
const GNOME_SPEED := 3.6

var _rounds := Rounds.new(0, 1, SECONDS, SHOW_SECONDS)
var _aim: Array[Vector2] = [Vector2(-2.5, 2.6), Vector2(2.5, 2.6)]
var _way: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _reload: Array[float] = [0.0, 0.0]
var _fired: Array[int] = [0, 0]
var _shot_at: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _last: Array[String] = ["", ""]
## {id, kind, pos, speed, down}, down je čas do návratu, nula znamená, že terč stojí.
var _targets: Array[Dictionary] = []
var _gnome_in := 5.0


func info() -> Dictionary:
	return {id = "strelnice", title = "Pouťová střelnice", kind = "duel", controls = ["joystick", "tlacitko"], landscape = true, maps = ["kopec"],
			rules = "Miř a střílej, terče jsou společné. Plechovka 1, kachna 2, malá kachna 3, zlatý trpaslík 5."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	for i in 6:
		_add("plechovka", Vector2(-4.5 + 1.8 * i, 4.24), 0.0)
	for i in 5:
		_add("kachna", Vector2(-LANE + 2.64 * i, 2.04), 1.5)
	for i in 4:
		_add("mala", Vector2(-LANE + 3.3 * i, 3.14), -2.2)
	_add("trpaslik", Vector2(-LANE, 4.4), 0.0)
	_targets[-1].down = INF
	_gnome_in = rng.randf_range(4.0, 7.0)


func _add(kind: String, pos: Vector2, speed: float) -> void:
	_targets.append({id = _targets.size(), kind = kind, pos = pos, speed = speed, down = 0.0})


func handle_input(player: int, data: Dictionary) -> void:
	if data.has("x") or data.has("y"):
		_way[player] = direction(data)
	var fire: Variant = data.get("fire")
	if fire is bool and fire and _rounds.playing() and _reload[player] <= 0.0:
		_shoot(player)


func _shoot(p: int) -> void:
	_reload[p] = RELOAD
	_fired[p] += 1
	_shot_at[p] = _aim[p]
	_last[p] = ""
	var best := {}
	var closest := INF
	for t in _targets:
		var far: float = t.pos.distance_to(_aim[p])
		if t.down > 0.0 or far > HIT_RADIUS[t.kind] * (1.0 + handicap[p]):
			continue
		# Trpaslík běhá před plechovkami, takže má přednost.
		if t.kind == "trpaslik":
			far = -1.0
		if far < closest:
			closest = far
			best = t
	if best.is_empty():
		return
	_last[p] = best.kind
	_rounds.add(p, POINTS[best.kind])
	match best.kind:
		"plechovka":
			best.down = CAN_SECONDS
		"trpaslik":
			_send_gnome_away(best)
		_:
			best.down = DUCK_SECONDS


func _send_gnome_away(t: Dictionary) -> void:
	t.down = INF
	_gnome_in = rng.randf_range(5.0, 8.0)


func tick(delta: float) -> void:
	while delta > 0.0:
		_advance(minf(delta, 0.05))
		delta -= 0.05


func _advance(delta: float) -> void:
	_rounds.tick(delta)
	for t in _targets:
		_move(t, delta)
	if not _rounds.playing():
		return
	for p in 2:
		_reload[p] = maxf(0.0, _reload[p] - delta * (1.0 + handicap[p]))
		# Malá výchylka míří jemně, plná přelétne celou střelnici.
		var way := _way[p] * _way[p].length() * AIM_SPEED
		_aim[p] = (_aim[p] + Vector2(way.x, -way.y) * delta).clamp(LOW, HIGH)
	_gnome_in -= delta
	var gnome := _targets[-1]
	if gnome.down == INF and _gnome_in <= 0.0:
		var side := 1.0 if rng.randi() % 2 == 0 else -1.0
		gnome.down = 0.0
		gnome.pos.x = -LANE * side
		gnome.speed = GNOME_SPEED * side


func _move(t: Dictionary, delta: float) -> void:
	t.down = maxf(0.0, t.down - delta)
	if t.kind == "trpaslik":
		if t.down == 0.0:
			t.pos.x += t.speed * delta
			if absf(t.pos.x) > LANE:
				_send_gnome_away(t)
		return
	t.pos.x += t.speed * delta
	if absf(t.pos.x) > LANE:
		t.pos.x -= signf(t.pos.x) * LANE * 2.0


func view_for(who: int) -> Dictionary:
	var v := _rounds.view()
	v.charge = _reload.map(func(r: float) -> float: return 1.0 - r / RELOAD)
	v.fired = _fired.duplicate()
	v.last = _last.duplicate()
	if who != PC:
		return v
	v.aim = _aim.duplicate()
	v.shot_at = _shot_at.duplicate()
	v.targets = _targets.map(func(t: Dictionary) -> Dictionary:
		return {id = t.id, kind = t.kind, pos = t.pos, way = signf(t.speed), up = t.down <= 0.0})
	return v


func result() -> Dictionary:
	return _rounds.result()
