class_name PcScreen
extends Control
## Základ překryvných obrazovek PC: ztmavené pozadí nebo noční sídliště a sloupec uprostřed.

var column: VBoxContainer


func _init(width := 900.0, shade := 0.9) -> void:
	Ui.fill(self)
	theme = Ui.theme()
	if shade >= 1.0:
		add_child(Backdrop.create(0.46, 24.0))
	else:
		var bg := ColorRect.new()
		bg.color = Color(Ui.INK, shade)
		add_child(Ui.fill(bg))
	var center := CenterContainer.new()
	add_child(Ui.fill(center))
	column = Ui.column(20)
	column.custom_minimum_size.x = width
	center.add_child(column)
