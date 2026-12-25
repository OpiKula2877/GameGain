extends SceneTree
## Spustí skutečnou hru pro zkoušky. Argumenty navíc:
##   --bot            mačká náhodná povolená tlačítka
##   --snimky=slozka  každé 2 s uloží snímek okna
##   --rychlost=4     zrychlí animace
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
		if not buttons.is_empty():
			buttons[_rng.randi() % buttons.size()].pressed.emit()


func _shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var i := 0
	while true:
		await create_timer(2.0).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%03d.png" % [dir,
				Main.option(_args, "profil", "pc"), i])
		i += 1
