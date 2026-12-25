class_name PhoneScreen
extends MarginContainer
## Základ obrazovky telefonu. Potomek postaví prvky v _build() a obnoví je v show_view().

signal action(data: Dictionary)

var column: VBoxContainer


func _init() -> void:
	for side in ["left", "right", "top", "bottom"]:
		# Nahoře zůstává místo pro tlačítko pauzy.
		add_theme_constant_override("margin_" + side, 62 if side == "top" else 20)
	column = Ui.column()
	add_child(column)
	_build()


func _build() -> void:
	pass


func show_view(_view: Dictionary) -> void:
	pass
