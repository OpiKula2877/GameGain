extends PhoneScreen
## Stánek: palice, cenovka a kolik je v kapse.

var _price: Counter
var _money: Counter
var _text: Label
var _yes: Button
var _no: Button


func _build() -> void:
	column.add_child(Ui.heading("Zlatá palice", 44))
	column.add_child(hero("palice", 150.0))
	_price = Counter.create("mince", 0, 60.0)
	column.add_child(Sticker.create(_price, Ui.ROSE, -4.0, 22))
	_text = Ui.label("", 22)
	column.add_child(_text)
	var pocket := Ui.row(10)
	pocket.alignment = BoxContainer.ALIGNMENT_CENTER
	var have := Ui.label("V kapse", 24, Ui.MUTED)
	have.autowrap_mode = TextServer.AUTOWRAP_OFF
	pocket.add_child(have)
	_money = Ui.money(0, 40.0)
	pocket.add_child(_money)
	column.add_child(pocket)
	_yes = Ui.button("Koupit", Ui.GOLD, 120)
	_yes.pressed.connect(func(): action.emit({a = "koupit", ano = true}))
	column.add_child(_yes)
	_no = Ui.button("Nechat být", Ui.MUTED)
	_no.pressed.connect(func(): action.emit({a = "koupit", ano = false}))
	column.add_child(_no)


func show_view(view: Dictionary) -> void:
	_price.value = view.price
	_money.value = view.money
	_text.text = "Levnější, protože už je načatá." if view.price < Economy.FIRST_PRICE else ""
	if view.missing > 0:
		_text.text = "Chybí ti %d. Obchodník dělá, že tě nezná." % view.missing
	_text.visible = _text.text != ""
	_yes.visible = view.missing == 0
	_no.text = "Nechat být" if view.missing == 0 else "Jít dál"
