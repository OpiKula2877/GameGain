extends PhoneScreen
## Hledání PC a ruční zadání adresy. Jediná obrazovka, kterou neposílá Herna.

signal join_requested(address: String)

## Pod touhle výškou je otevřená klávesnice a na ozdoby nezbývá místo.
const ROOMY := 660.0

var _list: VBoxContainer
var _status: Label
var _input: LineEdit
var _decor: Array[Control] = []
var _seen := {}


func _build() -> void:
	column.add_theme_constant_override("separation", 12)
	var logo := Ui.sign("HULIVA", 84, Ui.LEAF)
	column.add_child(logo)
	var eyes := hero("koukej", 90.0)
	column.add_child(eyes)
	_status = Ui.label("Hledám PC ve stejné Wi-Fi…", 22)
	column.add_child(_status)
	_list = Ui.column(10)
	column.add_child(_list)
	var gap := Ui.spacer()
	column.add_child(gap)
	var hint := Ui.label("Nenašlo se? Opiš adresu z obrazovky PC.", 18, Ui.MUTED)
	column.add_child(hint)
	_decor = [logo, eyes, gap, hint]
	_input = LineEdit.new()
	_input.placeholder_text = "192.168.1.20"
	_input.custom_minimum_size.y = 64
	_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Číselná klávesnice Androidu dovolí jen jednu tečku.
	_input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_URL
	_input.add_theme_font_size_override("font_size", 26)
	column.add_child(_input)
	var b := Ui.button("Připojit na adresu", Ui.GOLD, 76)
	b.pressed.connect(func():
		var a := _input.text.strip_edges().replace(",", ".")
		if a.is_valid_ip_address():
			join_requested.emit(a)
		else:
			set_status("Tohle není adresa. Vypadá třeba takhle: 192.168.1.20"))
	column.add_child(b)


func set_room(room: Vector2) -> void:
	super(room)
	for c in _decor:
		c.visible = room.y >= ROOMY


## Během připojování nejde klepnout znovu, jinak by se spojení pořád rušilo.
func set_busy(busy: bool) -> void:
	for b: Button in find_children("*", "Button", true, false):
		b.disabled = busy


func set_status(text: String) -> void:
	_status.text = text


func add_host(address: String, pc_name: String) -> void:
	if _seen.has(address):
		return
	_seen[address] = true
	var b := Ui.button("Připojit k %s" % (pc_name if pc_name != "" else address), Ui.LEAF, 96)
	b.pressed.connect(func(): join_requested.emit(address))
	_list.add_child(b)
	set_status("PC je na světě.")
