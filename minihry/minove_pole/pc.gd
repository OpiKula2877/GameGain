extends SceneScreen
## Dva záhony 4 x 4. Na záhonu hráče je vidět, co odkryl v soupeřově poli.

const PLACE := 2.75

var _beds: Array[Node3D] = []
## Pro každého hráče: políčko -> drn, a políčko -> co pod ním bylo.
var _tiles: Array[Dictionary] = [{}, {}]
var _found: Array[Dictionary] = [{}, {}]
var _cheered := false


func _build() -> void:
	look(Vector3(0, 7.0, 6.9), Vector3(0, 0.0, -0.35))
	Look.add_evening(world, 0.012)
	Look.plate(world, "cesta", Vector2(140, 140), 0.35)
	world.add_child(Ground.meadow(Rect2(-11, -10, 22, 16), 9000,
			func(x: float, z: float) -> bool: return z < -4.0 or absf(x) > 5.9, _random))
	for p in 2:
		var bed := Look.add(world, "zahon", Vector3(PLACE * (-1 if p == 0 else 1), 0, 0.45))
		_beds.append(bed)
		for i in 16:
			var at := _cell(i)
			_tiles[p][i] = Look.add(bed, "dlazdice", at, 0.0, 1.0)
		actor(p, Vector3(bed.position.x, 0, -2.75), 0.0, 1.35)
	for i in 10:
		Look.add(world, "plot", Vector3((i - 4.5) * 1.5, 0, -4.4), 0.0, 1.35)
	for spec: Array in [["konopi", -5.9, -2.2, 1.2], ["konopi", 5.9, -2.4, 1.3], ["konopi", 0.0, -3.0, 1.2],
			["ker", -6.6, 0.6, 1.3], ["ker", 6.7, 1.2, 1.4], ["houba", -5.8, 2.4, 1.2], ["houba", 5.7, 2.8, 1.1],
			["sud", 0.0, -1.9, 0.8], ["kamen", -6.4, 3.4, 0.9], ["strom", -7.0, -7.0, 1.7],
			["strom", 6.4, -7.4, 1.8], ["chata", 0.0, -8.6, 1.6]]:
		Look.add(world, spec[0], Vector3(spec[1], 0, spec[2]), 0.0, spec[3])


static func _cell(i: int) -> Vector3:
	return Vector3(i % 4 - 1.5, 0.06, i / 4 - 1.5)


static func points(n: int) -> String:
	return "%d %s" % [n, "bod" if n == 1 else ("body" if n >= 2 and n <= 4 else "bodů")]


## Kolik věcí daného druhu leží na záhonu hráče.
func count(kind: String, player: int) -> int:
	return _found[player].values().filter(func(n: Node3D) -> bool: return n.get_meta("decor") == kind).size()


func _update(view: Dictionary) -> void:
	match view.phase:
		"kladeni":
			title("Schovávají se miny… %d" % ceili(view.left))
			note("Kladou se telefonem, sem nekoukej.")
		"hledani":
			title("Kdo má víc bodů, než má strachu? %d" % ceili(view.left))
			note("")
		_:
			title("Tady byly zakopané")
	for p in 2:
		if view.phase == "kladeni":
			corner(p, "miny %d/3" % view.placed[p])
			continue
		corner(p, "BUM! 0" if view.hit[p] >= 0 else "%s%s" % [points(view.scores[p]),
				" (stačí)" if view.done[p] and view.phase == "hledani" else ""])
		for i: int in view.get("opened_%d" % p, []):
			_reveal(p, i, "mince")
		if view.hit[p] >= 0 and not _found[p].has(view.hit[p]):
			_reveal(p, view.hit[p], "mina")
			_explode(p, view.hit[p])
		for i: int in view.get("mines_%d" % (1 - p), []):
			_reveal(p, i, "mina")
	if view.phase == "odhaleni" and not _cheered and view.scores[0] != view.scores[1]:
		_cheered = true
		var winner := 0 if view.scores[0] > view.scores[1] else 1
		pawns[winner].celebrate()
		confetti(pawns[winner].position + Vector3(0, 1.8, 0.3))


func _reveal(p: int, i: int, kind: String) -> void:
	if _found[p].has(i):
		return
	var tile: Node3D = _tiles[p][i]
	var away := create_tween().set_parallel()
	away.tween_property(tile, "position:y", -0.25, 0.25)
	away.tween_property(tile, "rotation:x", 0.7, 0.25)
	away.finished.connect(tile.hide)
	var thing := Look.add(_beds[p], kind, _cell(i) + Vector3(0, 0.16 if kind == "mince" else -0.02, 0), 0.0, 0.01)
	if kind == "mince":
		thing.rotation.x = -0.75
	_found[p][i] = thing
	create_tween().tween_property(thing, "scale", Vector3.ONE * (1.35 if kind == "mince" else 1.25), 0.4) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if kind == "mince":
		pawns[p].hop()


func _explode(p: int, i: int) -> void:
	var at := _beds[p].position + _cell(i) + Vector3(0, 0.3, 0)
	Look.burst(world, at, [Color(3, 1.6, 0.4), Color(3, 0.7, 0.2), Color(2.4, 2.2, 1.2)] as Array[Color], 90, 6.0, 0.3, true, 0.7)
	Look.burst(world, at, [Color("4a2e1b"), Color("2c1b10")] as Array[Color], 90, 7.0, 0.14)
	var smoke := Look.smoke(0.9, 22, 3.0, Color(0.2, 0.17, 0.2, 0.6))
	smoke.preprocess = 0.0
	smoke.position = at
	world.add_child(smoke)
	var flash := lamp(at + Vector3(0, 0.5, 0), Color("ff9040"), 9.0, 8.0)
	create_tween().tween_property(flash, "light_energy", 0.0, 0.6).finished.connect(flash.queue_free)
	pawns[p].fall()
	shake()


func _process(delta: float) -> void:
	super(delta)
	for p in 2:
		for thing: Node3D in _found[p].values():
			if thing.get_meta("decor") == "mince":
				thing.rotation.y = sin(_age * 1.8 + thing.position.x) * 0.5
