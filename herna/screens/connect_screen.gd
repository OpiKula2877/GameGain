class_name ConnectScreen
extends PcScreen
## PC před hrou: vývěsní štít, dvě sedadla, adresy a rada k firewallu. Kdo je sám, může hrát proti botovi.

signal bot_wanted

var bot_button: Button

var _seats: Array[Dictionary] = []
var _address: Label


func _init() -> void:
	super(880.0, 0.62)
	column.add_child(Ui.sign("HULIVA", 170, Ui.LEAF))
	column.add_child(Ui.label("Otevřete appku v telefonech. PC si najdou samy.", 30))
	var seats := Ui.row(28)
	column.add_child(seats)
	for i in 2:
		var line := Ui.row(18)
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		var phone := Ui.picture("telefon", 110.0)
		line.add_child(phone)
		var texts := Ui.column(2)
		texts.alignment = BoxContainer.ALIGNMENT_CENTER
		texts.add_child(Ui.number("Hráč %d" % (i + 1), 34, Ui.PLAYER[i]))
		var state := Ui.label("", 24)
		state.autowrap_mode = TextServer.AUTOWRAP_OFF
		texts.add_child(state)
		line.add_child(texts)
		var panel := Ui.neon_panel(line, Ui.PLAYER[i], 22, false)
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		seats.add_child(panel)
		_seats.append({panel = panel, phone = phone, state = state})
	bot_button = Ui.button("Hrát proti botovi", Ui.LEAF, 84)
	bot_button.pressed.connect(func() -> void: bot_wanted.emit())
	column.add_child(bot_button)
	_address = Ui.label("", 26, Ui.GOLD)
	column.add_child(_address)
	column.add_child(Ui.label("Windows se ptá na firewall? Povol soukromé sítě. "
			+ "Telefony a PC musí být na stejné Wi-Fi.", 20, Ui.MUTED))
	set_seats([false, false])


func set_seats(taken: Array) -> void:
	bot_button.visible = taken.count(true) == 1
	for i in 2:
		var seat := _seats[i]
		seat.state.text = "sedí a čeká" if taken[i] else "zatím nikde"
		seat.phone.modulate = Color.WHITE if taken[i] else Color(0.45, 0.4, 0.6)
		seat.panel.add_theme_stylebox_override("panel", Ui.neon(Ui.PLAYER[i], Color(Ui.NIGHT, 0.94), 22, taken[i]))


func set_addresses(list: Array[String]) -> void:
	if list.is_empty():
		_address.text = "PC není v žádné síti. Připoj ho k Wi-Fi."
	else:
		_address.text = "Ruční adresa: " + "   nebo   ".join(list)


func set_error(text: String) -> void:
	_address.text = text
	_address.add_theme_color_override("font_color", Ui.ROSE)
