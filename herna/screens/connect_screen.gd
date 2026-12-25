class_name ConnectScreen
extends Control
## PC před hrou: adresy, dvě sedadla a rada k firewallu.

var _seats: Array[Label] = []
var _address: Label


func _init() -> void:
	Ui.fill(self)
	var bg := ColorRect.new()
	bg.color = Ui.NIGHT
	add_child(Ui.fill(bg))
	var center := CenterContainer.new()
	add_child(Ui.fill(center))
	var col := Ui.column(22)
	col.custom_minimum_size.x = 820
	center.add_child(col)
	col.add_child(Ui.label("HULIVA", 110, Ui.LEAF))
	col.add_child(Ui.label("Otevřete appku v telefonech. PC si najdou samy.", 28))
	var seats := Ui.row(24)
	col.add_child(seats)
	for i in 2:
		var l := Ui.label("", 28, Ui.PLAYER[i])
		_seats.append(l)
		var p := Ui.panel(l)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.custom_minimum_size.y = 120
		seats.add_child(p)
	_address = Ui.label("", 24, Ui.GOLD)
	col.add_child(_address)
	col.add_child(Ui.label("Windows se ptá na firewall? Povol soukromé sítě. "
			+ "Telefony a PC musí být na stejné Wi-Fi.", 20, Ui.MUTED))
	set_seats([false, false])


func set_seats(taken: Array) -> void:
	for i in 2:
		_seats[i].text = "Hráč %d\n%s" % [i + 1, "sedí" if taken[i] else "čekáme…"]


func set_addresses(list: Array[String]) -> void:
	if list.is_empty():
		_address.text = "PC není v žádné síti. Připoj ho k Wi-Fi."
	else:
		_address.text = "Ruční adresa: " + "   nebo   ".join(list)


func set_error(text: String) -> void:
	_address.text = text
	_address.add_theme_color_override("font_color", Ui.ROSE)
