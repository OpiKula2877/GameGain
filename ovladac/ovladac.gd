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
var _bar: Control
var _pause: Button
var _player: Label
var _offline: PanelContainer
var _keyboard := 0
var _landscape := false
var _check_notch := 0.0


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
	net.connected.connect(_on_connected)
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
	theme = Ui.theme()
	add_child(Backdrop.create())
	_holder = MarginContainer.new()
	add_child(Ui.fill(_holder))
	_bar = Control.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(Ui.fill(_bar))
	_apply_safe_area()
	# Skutečné otočení displeje přijde až po chvíli, okraje se počítají znovu s ním.
	resized.connect(_apply_safe_area)
	_player = Ui.number("", 18)
	_player.position = Vector2(24, 14)
	_player.size.y = 44
	_bar.add_child(_player)
	_pause = Ui.button("II", Ui.PLUM.lightened(0.12), 46)
	(_pause as ChunkyButton).text_size = 18
	_pause.custom_minimum_size = Vector2(54, 46)
	_place_pause()
	_pause.pressed.connect(func(): net.send_action({a = "pauza"}))
	_bar.add_child(_pause)
	var lost := Ui.column(10)
	lost.add_child(Ui.label("Ztracené spojení, zkouším znovu…", 20, Ui.INK))
	var back := Ui.button("Zpět na hledání", Ui.CREAM, 64)
	back.pressed.connect(_leave)
	lost.add_child(back)
	_offline = Ui.panel(lost, Ui.GOLD)
	_offline.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_offline.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_offline.visible = false
	add_child(_offline)


## Kolik bodů má obrazovka na displeji daného rozměru. Dlouhý telefon dostane víc na výšku.
static func logical_size(screen: Vector2i) -> Vector2:
	var base := Vector2(BASE_SIZE) if screen.x <= screen.y else Vector2(BASE_SIZE.y, BASE_SIZE.x)
	var scale := minf(screen.x / base.x, screen.y / base.y)
	return Vector2(screen) / scale


## Odsadí obsah od výřezu a zaoblených rohů displeje. Na šířku bývá výřez po straně.
func _apply_safe_area() -> void:
	if OS.has_feature("mobile"):
		var margins := safe_margins(DisplayServer.get_display_safe_area(), DisplayServer.screen_get_size(), _keyboard)
		for side: String in margins:
			_holder.add_theme_constant_override("margin_" + side, margins[side])
		# Lišta s hráčem a pauzou uhne výřezu spolu s obsahem.
		_bar.offset_left = margins.left
		_bar.offset_top = margins.top
		_bar.offset_right = -margins.right
	_give_room()


static func safe_margins(safe: Rect2i, screen: Vector2i, keyboard: int) -> Dictionary:
	var ratio := logical_size(screen).x / screen.x
	return {left = int(safe.position.x * ratio), top = int(safe.position.y * ratio),
			right = int((screen.x - safe.end.x) * ratio), bottom = bottom_margin(screen.y - safe.end.y, keyboard, ratio)}


func _give_room() -> void:
	if _screen:
		_screen.set_room(size - Vector2(
				_holder.get_theme_constant("margin_left") + _holder.get_theme_constant("margin_right"),
				_holder.get_theme_constant("margin_top") + _holder.get_theme_constant("margin_bottom")))


## Hry s joystickem se drží na šířku. Otáčí se jen při změně, ne s každým pohledem.
func _set_landscape(on: bool) -> void:
	if on == _landscape:
		return
	_landscape = on
	var base := Vector2i(BASE_SIZE.y, BASE_SIZE.x) if on else BASE_SIZE
	_place_pause()
	if not is_inside_tree():
		return
	get_window().content_scale_size = base
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE if on else DisplayServer.SCREEN_PORTRAIT)
	else:
		get_window().size = base


## Na výšku je pauza v rohu, na šířku uprostřed nahoře, kam nedosáhne ani jeden palec.
func _place_pause() -> void:
	_pause.set_anchors_preset(Control.PRESET_CENTER_TOP if _landscape else Control.PRESET_TOP_RIGHT)
	_pause.offset_left = -27 if _landscape else -70
	_pause.offset_right = _pause.offset_left + 54
	_pause.offset_top = 8
	_pause.offset_bottom = 54


## Klávesnice nesmí zakrýt pole, do kterého se píše.
static func bottom_margin(safe: int, keyboard: int, ratio: float) -> int:
	return int(maxi(safe, keyboard) * ratio)


func _process(delta: float) -> void:
	# Otočení o půl kruhu nezmění rozměr okna, ale výřez přeskočí na druhou stranu.
	_check_notch -= delta
	if _landscape and _check_notch <= 0.0:
		_check_notch = 0.5
		_apply_safe_area()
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
	_give_room()
	# Minihra naskočí hned, v Šerifovi se měří čas od prvního snímku.
	if screen_name != "minihra":
		Ui.flicker_in(_screen)


func _show_connect(status: String) -> void:
	_set_landscape(false)
	_show_screen("pripojeni", ConnectScreen)
	_step = 0
	_pause.visible = false
	_show_player(-1)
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


## Po výpadku se obrazovka postaví znovu. Co hráč pustil bez spojení, to k PC nedorazilo,
## a teprve nové ovládání ohlásí, že nic nedrží.
func _on_connected() -> void:
	_offline.visible = false
	if _screen_name != "pripojeni":
		_screen_name = ""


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
	# Pauza zůstane tak, jak hráč telefon zrovna drží.
	if screen_name != "pauza":
		_set_landscape(view.get("landscape", false))
	if screen_name != _screen_name:
		_show_screen(screen_name, SCREENS[screen_name])
	_pause.visible = view.get("can_pause", false)
	_show_player(view.get("player", -1) if screen_name != "lobby" else -1)
	_screen.show_view(view)


## Čí je tenhle telefon, barvou i číslem.
func _show_player(player: int) -> void:
	_player.visible = player >= 0
	if player >= 0:
		_player.text = "Hráč %d" % (player + 1)
		_player.add_theme_color_override("font_color", Ui.PLAYER[player])


func _on_action(data: Dictionary) -> void:
	data.step = _step
	net.send_action(data)


func _on_refused(reason: String) -> void:
	var text := "U stolu už sedí dva. Kup si vlastní kopec."
	if reason == "verze":
		text = "Telefon a PC mají jinou verzi hry. Nainstaluj stejnou."
	_show_connect(text)
