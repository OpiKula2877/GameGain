class_name FitLabel
extends Label
## Nadpis, který se zmenší, aby se nejdelší slovo vešlo na řádek.

## Základní velikost písma, ze které se zmenšuje.
var text_size := 40:
	set(v):
		text_size = v
		_fit()

var _fitted := ""


func _init() -> void:
	resized.connect(_fit)
	minimum_size_changed.connect(_check_text)
	draw.connect(_check_text)


func _check_text() -> void:
	if text != _fitted:
		_fit()


func _fit() -> void:
	_fitted = text
	if autowrap_mode == TextServer.AUTOWRAP_OFF:
		add_theme_font_size_override("font_size", text_size)
		return
	var fits := Ui.fitting_size(get_theme_font("font"), text, text_size, size.x)
	if fits != get_theme_font_size("font_size"):
		add_theme_font_size_override("font_size", fits)
