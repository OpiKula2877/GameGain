extends SceneTree
## Vyrobí obrázky pro PC i telefon do ui/obrazky: fotky modelů, portréty figurek a ikony ze SVG.
## godot --path . -s grafika/obrazky.gd                         všechno, co patří k UI
## godot --path . -s grafika/obrazky.gd -- --modely=pizza,holub jen tyto modely
## Další volby: --otoceni=stupně, --sklon=stupně, --velikost=pixely. Potom spusť --import.

const TARGET := "res://ui/obrazky/"
const ICONS := "res://grafika/ikony/"
const MODELS: Array[String] = ["kostka", "ctyrsten", "palice", "mince", "mina", "revolver", "brko", "tlampac",
		"kaktus", "houba", "konopi", "gauc", "sud", "cednik", "koule", "baret", "lucerna", "chata", "kapr", "babka", "kamen"]
## Natočení a sklon, když modelu nesluší výchozí pohled.
const ANGLES := {"kostka": [32.0, 28.0], "ctyrsten": [20.0, 16.0], "mince": [22.0, 6.0], "mina": [20.0, 32.0],
		"revolver": [-78.0, 8.0], "brko": [-14.0, 8.0], "tlampac": [0.0, 2.0], "palice": [20.0, 8.0]}
const RENDER := 1024

var _view: SubViewport
var _camera: Camera3D


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var size := Main.option(args, "velikost", "256").to_int()
	var only := Main.option(args, "modely", "")
	await process_frame
	_studio()
	for name in (only.split(",") if only != "" else PackedStringArray(MODELS)):
		var angle: Array = ANGLES.get(name, [22.0, 14.0])
		var turn := Main.option(args, "otoceni", str(angle[0])).to_float()
		var tilt := Main.option(args, "sklon", str(angle[1])).to_float()
		await _shoot(_thing(name), name, turn, tilt, size)
	if only == "":
		for id: String in Pawn.HEAD:
			await _shoot(Look.model(id), "portret_" + id, 14.0, 3.0, size, true)
		for file in DirAccess.get_files_at(ICONS):
			if file.ends_with(".svg") and not file.begins_with("_"):
				_icon(file.trim_suffix(".svg"), size)
	quit()


## Kostky mají čísla jen ve hře, ne v modelu.
func _thing(name: String) -> Node3D:
	return {"kostka": CubeDie, "ctyrsten": TetraDie}[name].new() if name in ["kostka", "ctyrsten"] else Look.model(name)


func _studio() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i.ONE * RENDER
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_8X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_view)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.environment = Look.studio()
	_camera.environment.ambient_light_energy = 0.5
	_camera.environment.adjustment_enabled = true
	_camera.environment.adjustment_contrast = 1.08
	_camera.environment.adjustment_saturation = 1.18
	# Zlato a chrom potřebují co odrážet, soumrak je na fotku moc tmavý.
	var glow := ProceduralSkyMaterial.new()
	glow.sky_top_color = Color("fff1d8")
	glow.sky_horizon_color = Color("ffe2c0")
	glow.ground_horizon_color = Color("c9a6ff")
	glow.ground_bottom_color = Color("5b3fa8")
	glow.sky_energy_multiplier = 0.95
	_camera.environment.sky = Sky.new()
	_camera.environment.sky.sky_material = glow
	_view.add_child(_camera)
	for spec: Array in [[Vector3(-0.65, 0.55, 0), "fff0dc", 1.5, true], [Vector3(-0.25, PI - 0.7, 0), "b58cff", 1.6, false],
			[Vector3(-0.1, -0.9, 0), "ffd0c0", 0.45, false]]:
		var light := DirectionalLight3D.new()
		light.rotation = spec[0]
		light.light_color = Color(spec[1])
		light.light_energy = spec[2]
		light.shadow_enabled = spec[3]
		_view.add_child(light)


## Portrét zabere jen hlavu a ramena.
func _shoot(model: Node3D, name: String, turn: float, tilt: float, size: int, bust := false) -> void:
	model.rotation_degrees.y = turn
	_view.add_child(model)
	var direction := Vector3.BACK.rotated(Vector3.RIGHT, -deg_to_rad(tilt))
	_camera.look_at_from_position(direction * 6.0, Vector3.ZERO)
	_camera.near = 0.1
	var frame := _bounds(model)
	if bust:
		var side := frame.size.y * 0.66
		frame = Rect2(-side / 2.0, frame.end.y - side, side, side)
	var center := frame.get_center()
	_camera.size = maxf(frame.size.x, frame.size.y) * (1.0 if bust else 1.09)
	_camera.position += _camera.basis.x * center.x + _camera.basis.y * center.y
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var photo := _view.get_texture().get_image()
	_save(photo if bust else _sticker(photo), name, size)
	model.queue_free()
	await process_frame


## Vystřižená samolepka: světlý okraj, aby byla i tmavá věc vidět na tmavém tlačítku.
func _sticker(photo: Image) -> Image:
	photo.convert(Image.FORMAT_RGBA8)
	var all := Rect2i(0, 0, RENDER, RENDER)
	var paper := Image.create_empty(RENDER, RENDER, false, Image.FORMAT_RGBA8)
	paper.fill(Color("fff8e6"))
	var out := Image.create_empty(RENDER, RENDER, false, Image.FORMAT_RGBA8)
	for i in 32:
		out.blit_rect_mask(paper, photo, all, Vector2i(Vector2.from_angle(TAU * i / 32.0) * 26.0))
	out.blend_rect(photo, all, Vector2i.ZERO)
	return out


## Obrys modelu v rovině kamery, podle skutečných bodů sítě.
func _bounds(model: Node3D) -> Rect2:
	var out := Rect2()
	var first := true
	var to_camera := _camera.global_transform.affine_inverse()
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for v in m.mesh.get_faces():
			var p := to_camera * (m.global_transform * v)
			out = Rect2(p.x, p.y, 0, 0) if first else out.expand(Vector2(p.x, p.y))
			first = false
	return out


## Ruku mají ikony společnou: <ruka x y s r/> se nahradí obsahem _ruka.svg.
func _icon(name: String, size: int) -> void:
	var svg := FileAccess.get_file_as_string(ICONS + name + ".svg")
	var tag := RegEx.create_from_string("<ruka x=\"(.+?)\" y=\"(.+?)\" s=\"(.+?)\" r=\"(.+?)\"/>")
	for m in tag.search_all(svg):
		svg = svg.replace(m.get_string(), "<g transform=\"translate(%s %s) rotate(%s) scale(%s)\">%s</g>" % [m.get_string(1),
				m.get_string(2), m.get_string(4), m.get_string(3), FileAccess.get_file_as_string(ICONS + "_ruka.svg")])
	var image := Image.new()
	image.load_svg_from_string(svg, 4.0)
	_save(image, name, size)


func _save(image: Image, name: String, size: int) -> void:
	image.convert(Image.FORMAT_RGBA8)
	image.fix_alpha_edges()
	image.resize(size, size, Image.INTERPOLATE_LANCZOS)
	var path := TARGET + name + ".webp"
	# Telefon má celý balík malý: portrét do 40 kB, ostatní do 15 kB.
	var limit := (40 if name.begins_with("portret_") else 15) * 1024
	for quality: float in [0.88, 0.75, 0.6, 0.45]:
		image.save_webp(path, true, quality)
		if FileAccess.get_file_as_bytes(path).size() <= limit:
			break
	# Zmenšené obrázky potřebují mipmapy, jinak se na malých ikonách drolí hrany.
	if not FileAccess.file_exists(path + ".import"):
		var file := FileAccess.open(path + ".import", FileAccess.WRITE)
		file.store_string("[remap]\n\nimporter=\"texture\"\ntype=\"CompressedTexture2D\"\n\n[params]\n\n"
				+ "compress/mode=1\ncompress/lossy_quality=0.9\nmipmaps/generate=true\n")
	print("%s: %d kB" % [name, FileAccess.get_file_as_bytes(path).size() / 1024])
