extends SceneScreen
## Špalek před chatou. Sekera kmitá nad polenem, klepnutí ji pustí dolů.

const Logic := preload("res://minihry/polena/logic.gd")
const EYE := Vector3(0, 4.3, 9.4)
const AIM := Vector3(0, 2.45, 0)
## Horní plocha špalku a výška polena na něm.
const TOP := 1.2
const LOG := 1.38
## Jak daleko od středu sekera kmitá a jak vysoko visí ostří.
const SWING := 2.3
const HANG := 3.15

var _axe: Node3D
var _mark: MeshInstance3D
var _halves: Array[Node3D] = []
var _view := {}
var _chop := 0.0
var _split := false


func _build() -> void:
	look(EYE, AIM)
	var back := HillBackdrop.new(Rect2(-10, -5, 20, 11), 4200, func(x: float, z: float) -> bool: return Vector2(x, z).length() > 1.9)
	world.add_child(back)
	back.forest(-9.0, -15.0, 19.0, 24)
	back.put([["chata", -4.6, -4.4, 0.35, 3.0], ["ker", 6.6, -3.0, 0.5, 1.4], ["plot", 5.0, -4.2, 0.0, 1.5], ["plot", 6.6, -4.2, 0.0, 1.5],
			["plot", 8.2, -4.2, 0.0, 1.5], ["lucerna", 4.4, -2.2, 2.6, 1.7]])
	lamp(Vector3(4.0, 2.4, -1.7), Color("ffa552"), 2.2, 6.0)
	lamp(Vector3(-3.6, 1.6, -1.8), Color("ffb85e"), 1.6, 5.0)
	Look.add(world, "polena_spalek", Vector3.ZERO, 0.4, 1.5)
	# Na vyšším špalku je figurka vidět i za polenem.
	Look.add(world, "polena_spalek", Vector3(0, 0, -2.0), 2.0, 1.22)
	for i in 9:
		_stacked(Vector3(3.5 + 0.62 * (i % 4) + 0.31 * (i / 4), 0.3 + 0.52 * (i / 4), -1.0), 0.2 * sin(i * 7.0))
	_axe = Look.add(world, "polena_sekera", Vector3(0, HANG, 0), 0.0, 1.35)
	# Pruh na polenu ukazuje, kam se trefit.
	_mark = Shapes.add(world, Shapes.box(Vector3(1, 0.03, 0.8)), Ui.LEAF, Vector3(0, TOP + LOG + 0.03, 0), Vector3.ZERO, 0.8)
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	actor(game.active_player if game else 0, Vector3(0, 0.98, -2.0), 0.0, 1.7)


## Poleno na hranici, řezem k divákovi.
func _stacked(at: Vector3, turn: float) -> void:
	for s in 2:
		var half := Look.add(world, "polena_pulka", at, 0.0, 0.78)
		half.basis = (Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.UP, turn + PI * s)).scaled(Vector3.ONE * 0.78)


func _stand_log() -> void:
	for h in _halves:
		h.queue_free()
	_halves.clear()
	_split = false
	for s in 2:
		_halves.append(Look.add(world, "polena_pulka", Vector3(0, TOP, 0), PI * s, 1.25))


func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	_view = view
	if first:
		title("Polena")
	clock(view.left if view.phase == "hra" else -1.0, 13.0)
	corner(view.player, "rozštípnuto: %d" % view.points)
	countdown(view.left if view.phase == "priprava" else 0.0, "SEKEJ!")
	var over: bool = view.phase in ["vysledek", "konec"]
	note("" if over else "Poleno %d ze %d" % [view.log + 1, Logic.LOGS])
	if news("log", view.log) or first:
		_stand_log()
	if news("blow", [view.log, view.last]) and not view.ready:
		_chop = 0.0
		get_tree().create_timer(0.1).timeout.connect(_land.bind(view.last))
	_mark.visible = view.ready and not over
	_mark.scale.x = view.zone * SWING * 2.0
	if over:
		present({points = view.points}, ["Topí se plynem", "Na podpal to stačí", "Zima bude teplá", "Tři ze tří!"][view.points])


func _land(last: Dictionary) -> void:
	var at := Vector3(last.at * SWING, TOP + LOG, 0)
	var chips: Array[Color] = [Color("f0c078"), Color("c98a4a"), Color("6b4428")]
	if last.hit:
		pop(at + Vector3(0, -0.5, 1.2), "KŘACH!", Ui.LEAF, 0.7)
		Look.burst(world, at, chips, 80, 6.0, 0.13, false, 1.1)
		shake(0.7)
		pawns[0].hop()
		_split = true
		for s in 2:
			_fling(_halves[s], 1.0 if s == 0 else -1.0)
		return
	pop(at + Vector3(0, -0.3, 1.2), "VEDLE", Ui.ROSE, 0.65)
	Look.burst(world, Vector3(at.x, 0.4 if absf(at.x) > 1.2 else TOP, 0.2), chips, 26, 3.5, 0.1, false, 0.8)
	shake(0.35)
	pawns[0].squash(0.9)
	if _split:
		return
	for h in _halves:
		var t := create_tween()
		t.tween_property(h, "position:y", TOP + 0.35, 0.1)
		t.tween_property(h, "position:y", TOP, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _fling(half: Node3D, side: float) -> void:
	var t := create_tween().set_parallel()
	t.tween_property(half, "position:x", side * 2.0, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(half, "position:y", 0.12, 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	t.tween_property(half, "rotation:z", -side * PI / 2.0, 0.55)
	t.tween_property(half, "position:z", 1.1, 0.55)


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	_chop += delta
	var x: float = _view.at * SWING
	var y := HANG
	var over: bool = _view.phase in ["vysledek", "konec"]
	if over:
		x = 1.0
		y = 1.15
	elif not _view.ready and not _view.last.is_empty():
		# Dopad, chvíli zaseknutá a zpátky nahoru.
		x = _view.last.at * SWING
		var bottom := TOP if absf(x) < 1.2 else 0.1
		if not _view.last.hit and absf(x) < 0.45:
			bottom = TOP + LOG
		y = lerpf(HANG, bottom, clampf(_chop / 0.1, 0.0, 1.0)) if _chop < 0.65 else lerpf(bottom, HANG, clampf((_chop - 0.65) / 0.3, 0.0, 1.0))
	else:
		y += 0.08 * sin(_age * 5.0)
	_axe.position = Vector3(x, y, 0.0)
	_axe.rotation.x = 0.35 if _view.ready and not over else 0.0
	if not over:
		var pawn := pawns[0]
		pawn.position.x = Smooth.num(pawn.position.x, x * 0.3, 14.0, delta)
		pawn.reach("nahoru" if _view.ready else "vpred", 0.1)
