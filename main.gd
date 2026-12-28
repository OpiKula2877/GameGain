class_name Main
extends Node
## Podle platformy spustí Hernu (PC) nebo Ovladač (telefon).


static func role_for(mobile: bool, args: PackedStringArray) -> String:
	return "ovladac" if mobile or args.has("--ovladac") else "herna"


## Hodnota argumentu --jmeno=hodnota.
static func option(args: PackedStringArray, name: String, default: String) -> String:
	for a in args:
		if a.begins_with("--%s=" % name):
			return a.get_slice("=", 1)
	return default


func _ready() -> void:
	var net := Net.new()
	net.name = "Net"
	add_child(net)
	var role := role_for(OS.has_feature("mobile"), OS.get_cmdline_user_args())
	var scene: Node = load("res://%s/%s.tscn" % [role, role]).instantiate()
	scene.net = net
	add_child(scene)
	if role == "herna":
		# Zkušební hra s roboty si volbu obrazu nepamatuje.
		add_child(load("res://herna/fullscreen.gd").new(
				"" if OS.get_cmdline_user_args().has("--bot") else "user://obraz.cfg"))
