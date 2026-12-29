extends SceneScreen
## Stěhování gauče: celé schodiště v řezu, na konci se kamera přiblíží k tomu, kam gauč došel.

const EYE := Vector3(0, 9.4, 10.6)
const AIM := Vector3(0, 1.9, 0.1)
const CRASHES := {"zed": ["BUM!", "OMÍTKA!", "PRÁSK!", "KŘUP!"], "soused0": ["MŮJ KAFE!"], "soused1": ["MLÁDEŽI!"], "soused2": ["MŮJ PYTEL!"],
		"pracka": ["ŽDÍMÁNÍ!"], "kytka": ["AU, KAKTUS!"], "boty": ["BOTNÍK!"], "kocarek": ["PRÁZDNÝ. UF."]}
const ENDS := {"doma": "Gauč je doma!", "pozde": "Přespí na schodech.", "rozbity": "Byl to gauč."}

var _view := {}
var _house: StehovaniHouse
var _load: StehovaniLoad
var _over := false


func _build() -> void:
	look(EYE, AIM)
	_house = StehovaniHouse.new()
	world.add_child(_house)
	for p in 2:
		actor(p, Vector3.ZERO, 0.0, StehovaniLoad.SIZE)
	_load = StehovaniLoad.new(_house, pawns)
	world.add_child(_load)


func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	if first:
		_house.turn(view.mirror)
	_view = view
	title("Stěhování gauče", Ui.CREAM)
	clock(view.left if view.phase == "nesou" else -1.0, view.total)
	countdown(view.ready_in, "ZVEDEJ!")
	_house.show_people(view, first)
	_load.follow(view, first)
	if news("hits", view.hits) and not view.crash.is_empty():
		_crash(view)
	_say(view)
	if view.phase == "konec" and not _over:
		_over = true
		_finish(view, first)


func _say(view: Dictionary) -> void:
	for p in 2:
		corner(p, "nárazy %d z %d" % [view.hits, view.most] if p == 1 else "patro %d ze 3" % (1 + clampi(int(view.progress * 3.0), 0, 2)))
	if view.phase != "nesou":
		note("Každý jeden konec. Nahoru a ke dveřím." if view.phase == "pripravit" else "")
	elif view.hits >= view.most:
		note("Ještě jednou a je po gauči!", Ui.ROSE)
	elif view.doors.any(func(d: Dictionary) -> bool: return d.state == "cvak"):
		note("Cvakl zámek. Někdo jde ven…", Ui.GOLD)
	elif view.walker.stuck:
		note("„To snad nemyslíte vážně.“", Ui.CREAM)
	else:
		note("")


func _crash(view: Dictionary) -> void:
	var at := _house.place(view.crash.at) + Vector3(0, 0.6, 0)
	var words: Array = CRASHES[view.crash.kind]
	# U zdi by nápis vyčníval z obrazovky.
	var word: String = words[_random.randi() % words.size()]
	var edge := 7.2 - word.length() * 0.22
	pop(Vector3(clampf(at.x, -edge, edge), at.y + 1.3, at.z), word, Ui.ROSE, 0.5)
	Look.burst(world, at, [Color("f0dcae"), Color("e8842a"), Color("fff6dc")] as Array[Color], 26, 3.4, 0.09)
	shake(0.5)
	_load.jolt()
	for p in pawns:
		p.squash(0.4)


func _finish(view: Dictionary, at_once: bool) -> void:
	_load.put_down(view.why == "rozbity", at_once)
	var at := _house.place(view.pos)
	if view.why == "rozbity":
		Look.burst(world, at + Vector3(0, 0.7, 0), [Color("fff6dc"), Color("f59a3a")] as Array[Color], 90, 4.6, 0.12)
	var x := clampf(at.x, -4.4, 4.4)
	travel(Vector3(x, at.y + 4.6, at.z + 7.4), Vector3(x, at.y + 1.25, at.z), 1.1)
	present({success = view.why == "doma"}, ENDS[view.why])
