class_name PcScreen
extends Control
## Základ překryvných obrazovek PC: tmavé pozadí a sloupec uprostřed.

var column: VBoxContainer


func _init(width := 900.0, shade := 0.9) -> void:
	Ui.fill(self)
	var bg := ColorRect.new()
	bg.color = Color(Ui.NIGHT, shade)
	add_child(Ui.fill(bg))
	var center := CenterContainer.new()
	add_child(Ui.fill(center))
	column = Ui.column(20)
	column.custom_minimum_size.x = width
	center.add_child(column)
