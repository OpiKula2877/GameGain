class_name Ovladac
extends Control
## Telefon: hledá PC, zobrazuje pohledy od Herny a posílá zpět akce.

const BASE_SIZE := Vector2i(405, 720)
const SCREENS := {
	"lobby": preload("res://ovladac/screens/lobby.gd"),
	"cekej": preload("res://ovladac/screens/wait.gd"),
	"pauza": preload("res://ovladac/screens/pause.gd"),
	"figurky": preload("res://ovladac/screens/pawn.gd"),
	"hod": preload("res://ovladac/screens/roll.gd"),
	"stanek": preload("res://ovladac/screens/stand.gd"),
	"huliva": preload("res://ovladac/screens/huliva.gd"),
	"pravidla": preload("res://ovladac/screens/rules.gd"),
	"minihra": preload("res://ovladac/screens/minigame.gd"),
	"finale": preload("res://ovladac/screens/finale.gd"),
	"statistiky": preload("res://ovladac/screens/stats.gd"),
}
const ConnectScreen := preload("res://ovladac/screens/connect.gd")

var net: Net

var _discovery: Discovery
var _config := ConfigFile.new()
var _config_path := ""
var _token := ""
var _last_address := ""
var _screen_name := ""
var _screen: PhoneScreen
var _step := 0
var _holder: MarginContainer
var _pause: Button
var _offline: PanelContainer
var _keyboard := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var window := get_window()
	window.content_scale_size = BASE_SIZE
	if not OS.has_feature("mobile"):
		window.size = BASE_SIZE
		window.title = "Huliva – ovladač %s" % Main.option(args, "profil", "")
	_load_config(Main.option(args, "profil", "telefon"))
	_build()
	net.view_received.connect(_on_view)
	net.refused.connect(_on_refused)
	net.disconnected.connect(func(): _offline.visible = _screen_name != "pripojeni")
	net.connected.connect(func(): _offline.visible = false)
	_discovery = Discovery.new()
	_discovery.found.connect(_on_found)
	add_child(_discovery)
	_show_connect("")
	var direct := Main.option(args, "adresa", "")
	if direct != "":
		_join(direct)


func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if _step > 0:
		net.send_action({a = "pauza"})
	else:
		get_tree().quit()


func _load_config(profile: String) -> void:
	_config_path = "user://ovladac_%s.cfg" % profile.validate_filename()
	_config.load(_config_path)
	_token = _config.get_value("hrac", "token", "")
	_last_address = _config.get_value("hrac", "adresa", "")
	if _token == "":
		_token = Crypto.new().generate_random_bytes(16).hex_encode()
		_config.set_value("hrac", "token", _token)
		_config.save(_config_path)


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Ui.NIGHT
	add_child(Ui.fill(bg))
	_holder = MarginContainer.new()
	add_child(Ui.fill(_holder))
	_apply_safe_area()
	_pause = Ui.button("II", Ui.PLUM, 44)
	_pause.add_theme_color_override("font_color", Ui.MUTED)
	_pause.add_theme_font_size_override("font_size", 18)
	_pause.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_pause.position += Vector2(-60, 12)
	_pause.custom_minimum_size = Vector2(48, 44)
	_pause.pressed.connect(func(): net.send_action({a = "pauza"}))
	add_child(_pause)
	var lost := Ui.column()
	lost.add_child(Ui.label("Ztracené spojení, zkouším znovu…", 20, Ui.NIGHT))
	var back := Ui.button("Zpět na hledání", Ui.CREAM, 56)
	back.pressed.connect(_leave)
	lost.add_child(back)
	_offline = Ui.panel(lost, Ui.GOLD)
	_offline.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_offline.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_offline.visible = false
	add_child(_offline)


## Odsadí obsah od výřezu a zaoblených rohů displeje.
func _apply_safe_area() -> void:
	if not OS.has_feature("mobile"):
		return
	var safe := DisplayServer.get_display_safe_area()
	var screen := DisplayServer.screen_get_size()
	var ratio := float(BASE_SIZE.x) / screen.x
	_holder.add_theme_constant_override("margin_top", int(safe.position.y * ratio))
	_holder.add_theme_constant_override("margin_bottom",
			bottom_margin(screen.y - safe.end.y, _keyboard, ratio))


## Klávesnice nesmí zakrýt pole, do kterého se píše.
static func bottom_margin(safe: int, keyboard: int, ratio: float) -> int:
	return int(maxi(safe, keyboard) * ratio)


func _process(_delta: float) -> void:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		return
	var height := DisplayServer.virtual_keyboard_get_height()
	if height != _keyboard:
		_keyboard = height
		_apply_safe_area()


func _show_screen(screen_name: String, script: GDScript) -> void:
	Ui.clear(_holder)
	_screen_name = screen_name
	_screen = script.new()
	_screen.action.connect(_on_action)
	_holder.add_child(_screen)


func _show_connect(status: String) -> void:
	_show_screen("pripojeni", ConnectScreen)
	_step = 0
	_pause.visible = false
	_offline.visible = false
	_screen.join_requested.connect(_join)
	if status != "":
		_screen.set_status(status)
	_discovery.start_search()


## Zapomene dosavadní PC, třeba když dostalo jinou adresu. Sedadlo drží token.
func _leave() -> void:
	net.close()
	_config.set_value("hrac", "adresa", "")
	_config.save(_config_path)
	_show_connect("")


func _join(address: String) -> void:
	_last_address = address
	if _screen_name == "pripojeni":
		_screen.set_status("Připojuji se na %s…" % address)
		_screen.set_busy(true)
		get_tree().create_timer(4.0).timeout.connect(func():
			if _screen_name == "pripojeni":
				_screen.set_busy(false)
				_screen.set_status("Zatím nic. Běží na PC Huliva a jste na stejné Wi-Fi?"))
	net.join(address, _token)


func _on_found(address: String, pc_name: String) -> void:
	if _screen_name != "pripojeni":
		return
	_screen.add_host(address, pc_name)
	# Návrat po zavření appky: na známé PC se připojí samo.
	if address == _config.get_value("hrac", "adresa", "") and not net.is_joining():
		_join(address)


func _on_view(view: Dictionary) -> void:
	if _screen_name == "pripojeni":
		_discovery.stop()
		_config.set_value("hrac", "adresa", _last_address)
		_config.save(_config_path)
	_offline.visible = false
	var screen_name: String = view.get("screen", "")
	if not SCREENS.has(screen_name):
		push_error("Neznámá obrazovka: %s" % screen_name)
		return
	_step = view.get("step", 0)
	if screen_name != _screen_name:
		_show_screen(screen_name, SCREENS[screen_name])
	_pause.visible = view.get("can_pause", false)
	_screen.show_view(view)


func _on_action(data: Dictionary) -> void:
	data.step = _step
	net.send_action(data)


func _on_refused(reason: String) -> void:
	var text := "U stolu už sedí dva. Kup si vlastní kopec."
	if reason == "verze":
		text = "Telefon a PC mají jinou verzi hry. Nainstaluj stejnou."
	_show_connect(text)
