extends SceneTree
## Spustí skutečnou hru pro zkoušky. Argumenty navíc:
##   --bot            mačká náhodná povolená tlačítka
##   --snimky=slozka  každé 2 s uloží snímek okna
##   --rychlost=4     zrychlí animace
##   --pokracovat     robot zvolí rozehranou hru
##   --konec=sekundy  ukončí program

var _args := OS.get_cmdline_user_args()
var _rng := RandomNumberGenerator.new()


func _initialize() -> void:
	Engine.time_scale = Main.option(_args, "rychlost", "1").to_float()
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	_rng.seed = hash(str(_args))
	if _args.has("--bot"):
		_bot()
	var dir := Main.option(_args, "snimky", "")
	if dir != "":
		_shots(dir)
	var end := Main.option(_args, "konec", "")
	if end != "":
		create_timer(end.to_float()).timeout.connect(quit)


func _bot() -> void:
	while true:
		await create_timer(0.25).timeout
		var buttons: Array = root.find_children("*", "Button", true, false).filter(
				func(b): return b.is_visible_in_tree() and not b.disabled and b.text not in ["II", "Konec", "Odveta", "Pokračovat v rozehrané", "Připojit na adresu"])
		if _args.has("--pokracovat"):
			for b: Button in root.find_children("*", "Button", true, false):
				if b.text == "Pokračovat v rozehrané" and b.is_visible_in_tree():
					print("pokračuji v rozehrané")
					buttons = [b]
		if not buttons.is_empty():
			buttons[_rng.randi() % buttons.size()].pressed.emit()
		for edit: LineEdit in root.find_children("*", "LineEdit", true, false):
			if edit.placeholder_text == "Tvůj tip":
				edit.text = ["pes", "hrad", "upír", "řízek"][_rng.randi() % 4]
		if _args.has("--ovladac"):
			_scribble()


func _shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var i := 0
	while true:
		await create_timer(2.0).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%03d.png" % [dir,
				Main.option(_args, "profil", "pc"), i])
		i += 1


## Klepnutí a krátký tah na náhodném místě, tedy střelba i kreslení.
func _scribble() -> void:
	var at := Vector2(_rng.randf_range(40, 360), _rng.randf_range(150, 500))
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = at
	root.push_input(press)
	for i in 6:
		var move := InputEventMouseMotion.new()
		move.position = at + Vector2(i * 9, sin(i) * 25)
		root.push_input(move)
	var release := press.duplicate()
	release.pressed = false
	release.position = at + Vector2(54, 0)
	root.push_input(release)
