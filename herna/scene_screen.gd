class_name SceneScreen
extends Control
## Základ miniher na PC: vlastní 3D scéna přes celou obrazovku, titulek a jmenovky.
## Potomek postaví scénu v _build() a každý pohled promítne v _update(view).

## Kolik scén je právě ve stromu, při výměně chvíli dvě.
static var _open := 0

## Minihra, kterou scéna ukazuje.
var game: Minigame
var pawns: Array[Pawn] = []
var world: Node3D
var camera: Camera3D

var _cast: Array[String] = ["pepa", "bob"]
var _names: Array[String] = ["Hráč 1", "Hráč 2"]
var _title: Label
var _title_box: PanelContainer
var _note: Label
var _note_box: PanelContainer
var _corners: Array[Label] = []
var _random := RandomNumberGenerator.new()
var _shake := 0.0
var _eye := Transform3D.IDENTITY
var _age := 0.0


## Jestli obrazovka patří právě téhle rozehrané minihře.
static func belongs(screen: Control, to: Minigame) -> bool:
	return screen is SceneScreen and (screen as SceneScreen).game == to


## Volat před přidáním do stromu.
func set_cast(ids: Array[String], names: Array[String]) -> void:
	_cast = ids
	_names = names


func _enter_tree() -> void:
	# Kopec pod scénou není vidět, tak ať se zbytečně nepočítá.
	_open += 1
	get_tree().root.disable_3d = true


func _exit_tree() -> void:
	_open -= 1
	get_tree().root.disable_3d = _open > 0


func _ready() -> void:
	Ui.fill(self)
	_random.seed = 7
	var box := SubViewportContainer.new()
	box.stretch = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(Ui.fill(box))
	var view := SubViewport.new()
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.positional_shadow_atlas_size = 4096
	box.add_child(view)
	world = Node3D.new()
	view.add_child(world)
	camera = Camera3D.new()
	camera.fov = 42.0
	world.add_child(camera)
	_build_labels()
	_build()


func show_view(view: Dictionary) -> void:
	_update(view)


func _build() -> void:
	pass


func _update(_view: Dictionary) -> void:
	pass


func _process(delta: float) -> void:
	_age += delta
	_shake = maxf(0.0, _shake - delta * 1.6)
	var sway := Vector3(sin(_age * 0.4) * 0.06, sin(_age * 0.53) * 0.04, 0)
	var jolt := Vector3(sin(_age * 71.0), cos(_age * 83.0), 0) * _shake * _shake * 0.18
	camera.transform = _eye.translated(sway + jolt)


func shake() -> void:
	_shake = 1.0


func look(from: Vector3, to: Vector3) -> void:
	_eye = Transform3D(Basis.IDENTITY, from).looking_at(to)
	camera.transform = _eye


## Figurka hráče. turn = 0 kouká do kamery.
func actor(player: int, pos: Vector3, turn: float, size: float, parent: Node3D = world) -> Pawn:
	var p := Pawn.new(_cast[player], player)
	p.position = pos
	p.rotation.y = turn
	p.scale = Vector3.ONE * size
	parent.add_child(p)
	pawns.append(p)
	return p


## Figurky, které zrovna nehrají, dělají diváky.
func spectators() -> Array[String]:
	var out: Array[String] = []
	for id: String in Pawn.HEAD:
		if not _cast.has(id):
			out.append(id)
	return out


func confetti(pos: Vector3) -> void:
	Look.burst(world, pos, [Ui.LEAF, Ui.GOLD, Ui.ROSE, Ui.PLAYER[0], Ui.PLAYER[1]] as Array[Color], 130, 6.5, 0.09, false, 2.4)


func text3d(parent: Node3D, pos: Vector3, size: float, color := Ui.NIGHT, width := 0.0) -> Label3D:
	var l := Label3D.new()
	l.font_size = 128
	l.pixel_size = size / 128.0
	l.modulate = color
	l.outline_size = 0
	l.position = pos
	if width > 0.0:
		l.width = width / l.pixel_size
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.line_spacing = -24.0
	parent.add_child(l)
	return l


func lamp(pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.light_specular = 0.3
	world.add_child(l)
	return l


func spot(from: Vector3, to: Vector3, color: Color, energy: float, angle := 32.0, shadow := true) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.spot_range = from.distance_to(to) * 1.8
	l.spot_angle = angle
	l.spot_attenuation = 0.6
	l.shadow_enabled = shadow
	l.shadow_blur = 1.5
	l.look_at_from_position(from, to)
	world.add_child(l)
	return l


# --- Popisky ---

func title(text: String, color := Ui.GOLD) -> void:
	_title.text = text
	_title.add_theme_color_override("font_color", color)
	_title_box.visible = text != ""


func note(text: String, color := Ui.CREAM) -> void:
	_note.text = text
	_note.add_theme_color_override("font_color", color)
	_note_box.visible = text != ""


## Jmenovka v rohu, pod jménem stav hráče.
func corner(player: int, text: String) -> void:
	_corners[player].text = "%s\n%s" % [_names[player], text]
	_corners[player].get_parent_control().visible = true


func _build_labels() -> void:
	_title = Ui.label("", 40, Ui.GOLD)
	_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	_title_box = Ui.panel(_title, Color(Ui.NIGHT, 0.86), 14)
	_title_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_title_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_title_box.offset_top = 16
	_note = Ui.label("", 30)
	_note.autowrap_mode = TextServer.AUTOWRAP_OFF
	_note_box = Ui.panel(_note, Color(Ui.NIGHT, 0.86), 14)
	_note_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_note_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_note_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_note_box.offset_bottom = -18
	for b: PanelContainer in [_title_box, _note_box]:
		b.visible = false
		add_child(b)
	for p in 2:
		var l := Ui.label("", 28, Ui.PLAYER[p])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if p == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		var box := Ui.panel(l, Color(Ui.NIGHT, 0.86), 14)
		box.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT if p == 0 else Control.PRESET_TOP_RIGHT)
		box.grow_horizontal = Control.GROW_DIRECTION_END if p == 0 else Control.GROW_DIRECTION_BEGIN
		box.offset_left = 18.0 if p == 0 else -18.0
		box.offset_right = box.offset_left
		box.offset_top = 16
		box.visible = false
		add_child(box)
		_corners.append(l)
