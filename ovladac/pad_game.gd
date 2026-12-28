class_name PadGame
extends PhoneGame
## Telefon na šířku jako herní ovladač: vlevo joystick, vpravo velké tlačítko, uprostřed stav hry.
## Joystick si najde střed pod palcem kdekoli v levé části a tlačítko bere celou pravou část.
## Potomek v _build() zavolá add_button("RÁZ") a napojí stick.moved a button.pressed_down.
## Hra jen s joystickem tlačítko nepřidá a joystick zabere i jeho místo.
##
## Hra patří do info() s landscape = true.

var stick: Joystick
## null, dokud ho hra nepřidá.
var button: HoldButton
## Prostřední sloupec, kam patří i vlastní ukazatele hry.
var middle: VBoxContainer

var _row: HBoxContainer


func _frame() -> void:
	_row = Ui.row(10)
	_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_row)
	stick = Joystick.new()
	stick.size_flags_stretch_ratio = 1.2
	_row.add_child(stick)
	middle = Ui.column(8)
	middle.custom_minimum_size.x = 190
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_child(middle)
	_head.add_theme_font_size_override("font_size", 32)
	middle.add_child(_head)
	middle.add_child(_sub)


func add_button(text: String) -> HoldButton:
	button = HoldButton.new(text)
	_row.add_child(button)
	return button


func show_view(view: Dictionary) -> void:
	super(view)
	stick.color = color()
	if button:
		button.color = color()
