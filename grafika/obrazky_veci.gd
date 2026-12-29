extends SceneTree
## Vyrenderuje věci do ui/obrazky/vec_<id>.webp jako samolepky s bílým okrajem, 192 × 192.
## Telefon nemá přístup k assets/, proto potřebuje hotové obrázky.
## godot --path . -s grafika/obrazky_veci.gd [-- --jen=kaktus,houba]

const SIDE := 192
const BORDER := 5

## id: [model, natočení doleva a doprava, pohled shora], čtvrtý údaj je nepovinný:
## další díly {model: místo}, nebo číslo hráče, jehož barvou se natře „pole“
const THINGS := {
	"kaktus": ["kaktus", 0.3, 0.15], "houba": ["houba", 0.3, 0.2], "palice": ["palice", 0.5, 0.15], "kapr": ["kapr", 0.35, 0.1],
	"mina": ["mina", 0.4, 0.45], "revolver": ["revolver", 1.35, 0.15], "lucerna": ["lucerna", 0.3, 0.1], "strom": ["strom", 0.0, 0.1],
	"gauc": ["gauc", 0.45, 0.3], "kachna": ["kachna", 0.75, 0.2], "sud": ["sud", 0.2, 0.3], "cednik": ["cednik", 0.4, 0.25],
	"paleta": ["paleta", 0.3, 0.3], "konopi": ["konopi", 0.0, 0.1], "mince": ["mince", 0.4, 0.2], "trpaslik": ["trpaslik", 0.35, 0.1],
	"krava": ["krava", 0.75, 0.15], "pracka": ["pracka", 0.45, 0.2], "raketa": ["raketa", 0.35, 0.1], "zachod": ["zachod_misa", 0.6, 0.3],
	"soused": ["okna_soused", 0.0, 0.05], "pytel_0": ["popelnice_pytel", 0.3, 0.1, 0], "pytel_1": ["popelnice_pytel", 0.3, 0.1, 1],
	"petarda": ["petardy_svazek", 0.3, 0.2], "kanystr": ["petardy_kanystr", 0.35, 0.15], "bota": ["petardy_bota", 0.25, 0.3],
	"salam": ["pizza_salam", 0.0, 1.0], "syr": ["pizza_syr", -0.5, 0.45], "ananas": ["pizza_ananas", 0.25, 0.1],
	"oliva": ["pizza_oliva", 0.1, 0.35], "vejce": ["pizza_vejce", 0.2, 0.9], "chilli": ["pizza_chilli", 0.15, 0.9],
	"cibule": ["pizza_cibule", 0.0, 1.05], "rajce": ["pizza_rajce", 0.0, 0.4], "okurka": ["pizza_okurka", 0.35, 0.7],
	"klobasa": ["pizza_klobasa", -0.2, 0.9], "krevet": ["pizza_krevet", 0.25, 0.1], "knedlik": ["pizza_knedlik", 0.0, 0.3],
	"ponozka": ["pizza_ponozka", 0.3, 0.15], "zuby": ["pizza_zuby", 0.3, 0.15],
	"netopyr": ["skvrny_netopyr", 0.0, 0.0], "krab": ["skvrny_krab", 0.0, 0.1], "chobotnice": ["skvrny_chobotnice", 0.0, 0.05],
	"lebka": ["skvrny_lebka", 0.0, 0.05], "motyl": ["skvrny_motyl", 0.0, 0.0], "pavouk": ["skvrny_pavouk", 0.0, 0.05],
	"plamenak": ["plamenak_kruh", -0.9, 0.15, {"plamenak_krk": Vector3(0, 0.42, 0.72)}],
	# Místa na mapách (Kde se sejdem?, Cesta domů).
	"lavicka": ["lavicka", 0.4, 0.3], "houpacka": ["houpacka", 0.4, 0.25], "piskoviste": ["piskoviste", 0.45, 0.6], "klepadlo": ["klepadlo", 0.35, 0.2],
	"kontejner": ["kontejner", 0.4, 0.3], "stanek": ["stanek", 0.35, 0.15], "vecerka": ["vecerka", 0.35, 0.25], "garaz": ["garaz", 0.45, 0.25],
	"trafacka": ["trafacka", 0.4, 0.25], "zastavka": ["zastavka", 0.3, 0.2], "prolezacka": ["prolezacka", 0.35, 0.2], "budka": ["budka", 0.35, 0.2],
	"automat": ["automat", 0.4, 0.15], "michacka": ["michacka", 0.45, 0.2], "chata": ["chata", 0.4, 0.25], "bar": ["bar", 0.35, 0.25],
	"svetlice_0": ["ohnostroj_raketa", 0.3, 0.1, 0],
	"svetlice_1": ["ohnostroj_raketa", 0.3, 0.1, 1],
	"vchod": ["cesta_vchod", 0.35, 0.2], "vykop": ["cesta_vykop", 0.4, 0.45], "hromada": ["cesta_hromada", 0.3, 0.3],
	"bagr": ["cesta_bagr", 0.55, 0.25], "kaluz": ["cesta_kaluz", 0.3, 0.8],
	"hodiny": ["sraz_hodiny", 0.35, 0.1], "pomnik": ["sraz_pomnik", 0.3, 0.12],
	"kelimek": ["kelimky_kelimek", 0.0, 0.15],
	"palka_0": ["pinec_palka", 0.35, 0.1, 0], "palka_1": ["pinec_palka", -0.35, 0.1, 1],
	"kr_rizek": ["rizky_rizek", 0.1, 0.05], "kr_klobasa": ["rizky_klobasa", 0.15, 0.1], "kr_cibule": ["rizky_cibule", 0.2, 0.15],
	"kr_buchta": ["rizky_buchta", 0.2, 0.3], "kr_budik": ["rizky_budik", 0.15, 0.05],
	"pas_kufr_0": ["paserak_kufr", 0.2, 0.15, 0], "pas_kufr_1": ["paserak_kufr", 0.2, 0.15, 1],
	"pas_batoh_0": ["paserak_batoh", 0.2, 0.15, 0], "pas_batoh_1": ["paserak_batoh", 0.2, 0.15, 1],
	"pas_taska_0": ["paserak_taska", 0.2, 0.15, 0], "pas_taska_1": ["paserak_taska", 0.2, 0.15, 1],
	"pas_ruka_0": ["paserak_ruka", 0.15, 0.05, 0], "pas_ruka_1": ["paserak_ruka", 0.15, 0.05, 1],
	"ko_rohlik": ["kosik_rohlik", 0.15, 0.1], "ko_mleko": ["kosik_mleko", 0.35, 0.15], "ko_salam": ["kosik_salam", 0.35, 0.3],
	"ko_papir": ["kosik_papir", 0.2, 0.35], "ko_energak": ["kosik_energak", 0.15, 0.15], "ko_banan": ["kosik_banan", 0.2, 0.05],
	"hrib": ["houby_hrib", 0.0, 0.2], "muchomurka": ["houby_muchomurka", 0.3, 0.2],
	"koruna": ["automat_koruna", 0.25, 0.2],
	"kapr_lov": ["kapr_ryba", -1.3, 0.12, {"kapr_ocas": Vector3(0, 0, -0.82)}],
}


func _initialize() -> void:
	_run()


func _run() -> void:
	var only := Main.option(OS.get_cmdline_user_args(), "jen", "").split(",", false)
	await process_frame
	DirAccess.make_dir_recursive_absolute("res://ui/obrazky")
	for id: String in THINGS:
		if only.is_empty() or only.has(id):
			await _render(id, THINGS[id])
	quit()


func _render(id: String, spec: Array) -> void:
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.size = Vector2i.ONE * SIDE * 4
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var env := WorldEnvironment.new()
	env.environment = Look.studio()
	env.environment.ambient_light_energy = 0.8
	view.add_child(env)
	for spec_light: Array in [[Vector3(-0.6, 0.9, 1.0), Color("fff0dc"), 1.9], [Vector3(0.9, 0.3, 0.5), Color("bcd0ff"), 0.7]]:
		var sun := DirectionalLight3D.new()
		sun.light_color = spec_light[1]
		sun.light_energy = spec_light[2]
		sun.look_at_from_position(spec_light[0], Vector3.ZERO)
		view.add_child(sun)
	var stand := Node3D.new()
	view.add_child(stand)
	var model := Look.add(stand, spec[0], Vector3.ZERO, spec[1])
	var extra: Variant = spec[3] if spec.size() > 3 else null
	if extra is Dictionary:
		for part: String in extra:
			Look.add(model, part, extra[part])
	elif extra is int:
		Look.paint(model, Ui.PLAYER[extra])
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(camera)
	_frame(camera, model, spec[2])
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	image.resize(SIDE, SIDE, Image.INTERPOLATE_LANCZOS)
	var path := "res://ui/obrazky/vec_%s.webp" % id
	_sticker(image).save_webp(path, true, 0.85)
	print("%s: %.1f kB" % [id, FileAccess.get_file_as_bytes(path).size() / 1024.0])
	view.queue_free()


## Kamera tak, aby model vyplnil obrázek a zbylo místo na okraj.
func _frame(camera: Camera3D, model: Node3D, pitch: float) -> void:
	camera.basis = Basis(Vector3.RIGHT, -pitch)
	var low := Vector2.INF
	var high := -Vector2.INF
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var points: PackedVector3Array = m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for i in range(0, points.size(), 3):
			var p := camera.basis.inverse() * (m.global_transform * points[i])
			low = low.min(Vector2(p.x, p.y))
			high = high.max(Vector2(p.x, p.y))
	var middle := (low + high) / 2.0
	camera.position = camera.basis * Vector3(middle.x, middle.y, 20.0)
	camera.size = maxf(high.x - low.x, high.y - low.y) * SIDE / (SIDE - BORDER * 2.0 - 6.0)


## Bílý okraj jako u samolepky, na tmavém telefonu je pak vidět i tmavá věc.
func _sticker(image: Image) -> Image:
	var out := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	for y in SIDE:
		for x in SIDE:
			var c := image.get_pixel(x, y)
			var near := 0.0
			if c.a < 0.99:
				for dy in range(-BORDER, BORDER + 1):
					for dx in range(-BORDER, BORDER + 1):
						var far := sqrt(dx * dx + dy * dy)
						if far <= BORDER + 0.5 and x + dx >= 0 and x + dx < SIDE and y + dy >= 0 and y + dy < SIDE:
							near = maxf(near, image.get_pixel(x + dx, y + dy).a * clampf(BORDER + 0.5 - far, 0.0, 1.0))
			var paper := Color("fff6e4")
			var a := maxf(c.a, near)
			out.set_pixel(x, y, Color(paper.lerp(c, c.a), a) if a > 0.0 else Color(paper, 0.0))
	return out
