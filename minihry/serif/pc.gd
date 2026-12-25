extends SceneScreen
## Přestřelka v pravé poledne. Povel svítí na tabuli mezi hráči.

const SIGN_WIDTH := 3.75

var _board: Node3D
var _text: Label3D
var _guns: Array[Node3D] = []
var _weed: Node3D
var _score: Array = []
var _phase := ""
var _dust := 0.0


func _build() -> void:
	look(Vector3(0, 1.9, 8.4), Vector3(0, 1.75, 0))
	Look.add_evening(world, 0.012)
	Look.plate(world, "pisek", Vector2(140, 140), 0.3)
	for i in 5:
		var x := (i - 2) * 4.3
		var house := Look.add(world, "saloon", Vector3(x, 0, -6.4 - absf(i - 2) * 0.35), -x * 0.03, 1.15)
		text3d(house, Vector3(0, 2.62, 0.66), 0.34, Color("5a2414")).text = ["BANKA", "HOLIČ", "SALOON", "POHŘEB", "LÉKÁRNA"][i]
	for spec: Array in [["kaktus", -5.6, -1.4, 1.2], ["kaktus", 6.0, -2.2, 1.45], ["kaktus", -7.6, -3.6, 1.0],
			["sud", -4.6, -2.7, 1.1], ["sud", -4.0, -3.2, 1.1], ["sud", 4.4, -2.9, 1.1], ["kamen", 4.9, 1.2, 0.5],
			["kamen", -5.2, 1.6, 0.6], ["kamen", 7.4, -0.4, 1.1]]:
		Look.add(world, spec[0], Vector3(spec[1], 0, spec[2]), spec[1], spec[3])
	_board = Look.add(world, "cedule", Vector3(0, 0, -1.5), 0.0, 1.08)
	Look.paint(_board, Ui.PLUM)
	_text = text3d(_board, Vector3(0, 2.35, 0.03), 1.0, Color.WHITE)
	for p in 2:
		var side := -1.0 if p == 0 else 1.0
		actor(p, Vector3(side * 2.75, 0, 0.5), -side * 1.02, 1.45)
		var gun := Look.add(world, "revolver", Vector3(side * 2.05, 0.68, 0.95), 0.0, 1.5)
		gun.rotation = Vector3(0.95, -side * PI / 2.0, 0)
		pawns[p].hold(gun)
		_guns.append(gun)
	_weed = Look.add(world, "ker", Vector3(-9, 0.3, -2.6), 0.0, 0.8)
	var straw := StandardMaterial3D.new()
	straw.albedo_color = Color("c79a5a")
	straw.roughness = 1.0
	var look_of_straw := Look.surface("listi", straw)
	for m: MeshInstance3D in _weed.find_children("*", "MeshInstance3D", true, false):
		m.set_surface_override_material(0, look_of_straw)


func sign_text() -> String:
	return _text.text


func _update(view: Dictionary) -> void:
	_show_cue(view.cue)
	title("%d : %d" % view.score, Ui.CREAM)
	note(view.message if view.message != "" else "Hraje se na %d" % view.need)
	for p in 2:
		corner(p, "zásahy: %d" % view.score[p])
	if view.phase != _phase:
		if view.phase == "vyhodnoceni" and not _score.is_empty():
			_finish_round(view.score)
		elif _phase == "vyhodnoceni":
			for p in 2:
				pawns[p].rise()
				_aim(p, false)
		_phase = view.phase
	_score = view.score.duplicate()


## Povel musí být vidět hned, telefon od něj měří reakci.
func _show_cue(cue: Dictionary) -> void:
	var text: String = cue.get("text", "")
	if text == _text.text:
		return
	_text.text = text
	if text == "":
		Look.paint(_board, Ui.PLUM)
		return
	var wide := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _text.font_size).x
	_text.pixel_size = minf(0.92 / _text.font_size, SIGN_WIDTH * 0.86 / wide)
	_text.position.y = 2.35 - 0.07 * _text.pixel_size * _text.font_size
	Look.paint(_board, Color("2f9e2f") if cue.green else Color("c9202f"), 0.9)


func _finish_round(score: Array) -> void:
	var winner := -1
	for p in 2:
		if score[p] > _score[p]:
			winner = p
	for p in 2:
		if winner < 0 or p == winner:
			_shoot(p)
	if winner >= 0:
		pawns[1 - winner].fall()
		Look.burst(world, pawns[1 - winner].position + Vector3(0, 0.2, 0), [Color("d9ad72"), Color("b98a55")] as Array[Color], 40, 2.6, 0.07)


func _aim(p: int, up: bool) -> void:
	create_tween().tween_property(_guns[p], "rotation:x", 0.0 if up else 0.95, 0.12)


func _shoot(p: int) -> void:
	var gun := _guns[p]
	pawns[p].rise()
	gun.rotation.x = 0.0
	var muzzle := gun.to_global(Vector3(0, 0.125, 0.5))
	Look.burst(world, muzzle, [Color(3, 2.2, 0.8), Color(3, 1.1, 0.3)] as Array[Color], 26, 2.2, 0.16, true, 0.35)
	var flash := lamp(muzzle, Color("ffb050"), 6.0, 5.0)
	create_tween().tween_property(flash, "light_energy", 0.0, 0.25).finished.connect(flash.queue_free)
	var smoke := Look.smoke(0.35, 10, 1.4)
	smoke.one_shot = true
	smoke.preprocess = 0.0
	smoke.explosiveness = 0.6
	smoke.position = muzzle
	smoke.finished.connect(smoke.queue_free)
	world.add_child(smoke)
	var kick := create_tween()
	kick.tween_property(gun, "rotation:x", -0.6, 0.06)
	kick.tween_property(gun, "rotation:x", 0.0, 0.3)
	shake()


func _process(delta: float) -> void:
	super(delta)
	_dust += delta
	var t := fmod(_dust, 11.0) / 11.0
	_weed.position = Vector3(-11.0 + 22.0 * t, 0.12 + absf(sin(_dust * 2.6)) * 0.4, -2.7)
	_weed.rotation = Vector3(0, 0.4, -_dust * 3.2)
