extends SceneScreen
## Ateliér: obraz vzniká na plátně, štětec sleduje malířův prst.

const TWISTS := {"": "", "jeden_tah": "Jedním tahem", "otocene": "Vzhůru nohama",
		"mizejici": "Mizející inkoust"}
const PIXELS := 1024
const SCALE := 1.24
const CENTER := Vector3(0, 2.05 * SCALE, 0.06)
const SIDE := 2.56 * SCALE

var _canvas: Control
var _surface: SubViewport
var _brush: Node3D
var _guesses: Label
var _guess_box: PanelContainer
var _view := {}
var _tip := Vector3.ZERO
var _painter := -1
var _done := false


func _build() -> void:
	look(Vector3(0, 2.62, 7.0), Vector3(0, 2.42, 0))
	Look.add_indoor(world, Color("ffe2c4"), 0.5)
	Look.plate(world, "drevo", Vector2(22, 16), 0.3, Color(0.95, 0.66, 0.44))
	var wall := Look.plate(world, "cihly", Vector2(24, 10), 0.42, Color(0.80, 0.42, 0.32))
	wall.rotation.x = PI / 2.0
	wall.position = Vector3(0, 5, -2.6)
	for spec: Array in [[-4.6, 3.5, 1.15, 0.05], [4.3, 3.7, 1.0, -0.06], [-2.9, 4.2, 0.7, -0.03]]:
		var frame := Look.add(world, "obraz", Vector3(spec[0], spec[1], -2.5), 0.0, spec[2])
		frame.rotation.z = spec[3]
	for side: float in [-1.0, 1.0]:
		Look.add(world, "opona", Vector3(side * 6.6, 0, -2.0), -side * 0.4, 1.05)
	Look.add(world, "sud", Vector3(-4.9, 0, -1.7), 0.0, 1.1)
	Look.add(world, "konopi", Vector3(-4.9, 0.8, -1.7), 0.0, 1.0)
	Look.add(world, "stojan", Vector3.ZERO, 0.0, SCALE)
	_build_canvas()
	spot(Vector3(-3.5, 6.5, 6.5), CENTER, Color("fff0d8"), 4.6, 30.0)
	spot(Vector3(4.5, 6.0, 5.5), Vector3(3.0, 0.8, 0.8), Color("e0c8ff"), 6.0, 24.0)
	spot(Vector3(-5.0, 6.0, 5.0), Vector3(-3.0, 0.8, 0.8), Color("ffdcb0"), 6.0, 24.0)
	lamp(Vector3(0, 5.2, -1.4), Color("ffb870"), 1.6, 7.0)
	Look.add(world, "koule", Vector3(2.35, 0, 1.35), 0.0, 1.0)
	lamp(Vector3(2.35, 1.0, 1.6), Color("b070ff"), 1.0, 2.2)
	_guesses = Ui.label("", 28)
	_guess_box = Ui.panel(_guesses, Color(Ui.NIGHT, 0.86), 16)
	_guess_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_guess_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_guess_box.offset_right = -18
	_guess_box.offset_left = -300
	_guess_box.offset_top = 90
	add_child(_guess_box)
	_guess_box.visible = false
	for p in 2:
		actor(p, Vector3.ZERO, 0.0, 1.55)


func _build_canvas() -> void:
	_surface = SubViewport.new()
	_surface.size = Vector2i(PIXELS, PIXELS)
	_surface.disable_3d = true
	_surface.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_surface)
	_canvas = Control.new()
	_canvas.size = Vector2(PIXELS, PIXELS)
	_canvas.draw.connect(_draw_canvas)
	_surface.add_child(_canvas)
	var quad := QuadMesh.new()
	quad.size = Vector2(SIDE, SIDE)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _surface.get_texture()
	m.roughness = 0.9
	m.metallic_specular = 0.1
	m.normal_enabled = true
	m.normal_texture = Look.texture("latka", "normal")
	m.normal_scale = 0.25
	var plane := MeshInstance3D.new()
	plane.mesh = quad
	plane.material_override = m
	plane.position = CENTER
	world.add_child(plane)


## Kdo maluje, víme až z prvního pohledu.
func _place(painter: int) -> void:
	_painter = painter
	for p in 2:
		var left := p == painter
		pawns[p].position = Vector3(-3.05 if left else 3.35, 0, 0.7)
		pawns[p].rotation.y = 0.5 if left else -0.45
	pawns[painter].wear("baret", 1.1)
	pawns[painter].hold(Look.add(world, "paleta", Vector3(-2.35, 0.95, 1.35), 0.3, 1.5))
	_brush = Look.add(world, "stetec", Vector3(-2.2, 1.5, 0.9), PI, 1.5)
	_tip = _brush.position


func painter_id() -> String:
	return pawns[_painter].id


func _update(view: Dictionary) -> void:
	if _painter < 0:
		_place(view.painter)
	var before: Array = _view.get("strokes", [])
	var changed: bool = _view.is_empty() or before != view.strokes or _view.has("success") != view.has("success")
	_view = view
	if view.has("success"):
		title("%s: %s" % ["Uhodnuto" if view.success else "Mělo to být", view.word], Ui.LEAF if view.success else Ui.ROSE)
		if not _done:
			_done = true
			if view.success:
				for p in pawns:
					p.celebrate()
				confetti(Vector3(-2.8, 3.0, 1.0))
				confetti(Vector3(2.8, 3.0, 1.0))
	elif view.phase == "vyber":
		title("Malíř vybírá námět… %d" % ceili(view.left))
	else:
		title("Co to je? %d" % ceili(view.left))
	note(TWISTS[view.twist], Ui.ROSE)
	_guesses.text = "Tipy věštce\n" + "\n".join(view.guesses)
	_guess_box.visible = not view.guesses.is_empty()
	if changed:
		_canvas.queue_redraw()
		_surface.render_target_update_mode = SubViewport.UPDATE_ONCE
		_follow_finger()


func _flipped() -> bool:
	return _view.twist == "otocene" and not _view.has("success")


func _follow_finger() -> void:
	if _view.strokes.is_empty() or _view.has("success"):
		_tip = Vector3(-2.2, 1.5, 0.9)
		return
	var p: Vector2 = _view.strokes[-1][-1]
	if _flipped():
		p = Vector2.ONE - p
	_tip = CENTER + Vector3((p.x - 0.5) * SIDE, (0.5 - p.y) * SIDE - 0.72, 0.42)


func _process(delta: float) -> void:
	super(delta)
	if _brush:
		_brush.position = _brush.position.lerp(_tip, 1.0 - exp(-delta * 14.0))


func _draw_canvas() -> void:
	var full := Rect2(0, 0, PIXELS, PIXELS)
	_canvas.draw_rect(full, Ui.CREAM)
	_canvas.draw_texture_rect(Look.texture("papir", "barva"), full, false, Color(1, 1, 1, 0.5))
	if _view.is_empty():
		return
	var flip := _flipped()
	var t := Transform2D(PI if flip else 0.0, Vector2(PIXELS, PIXELS) if flip else Vector2.ZERO) \
			* Transform2D.IDENTITY.scaled(Vector2(PIXELS, PIXELS))
	for s: PackedVector2Array in _view.strokes:
		var line := t * s
		_canvas.draw_circle(line[0], 8.0, Ui.NIGHT, true, -1.0, true)
		if line.size() > 1:
			_canvas.draw_circle(line[-1], 8.0, Ui.NIGHT, true, -1.0, true)
			_canvas.draw_polyline(line, Ui.NIGHT, 16.0, true)
