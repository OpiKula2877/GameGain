class_name Sticker
extends Control
## Samolepka nalepená trochu nakřivo. Drží velikost obsahu, takže funguje v řadách i sloupcích.

var _inner: PanelContainer


static func create(content: Control, color: Color, lean := -3.0, pad := 10) -> Sticker:
	var s := Sticker.new()
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style := Ui.box(color, 9, pad)
	style.content_margin_top = pad * 0.35
	style.content_margin_bottom = pad * 0.35
	style.set_border_width_all(4)
	style.border_color = Color("fff8e6")
	style.shadow_color = Color(Ui.INK, 0.7)
	style.shadow_size = 3
	style.shadow_offset = Vector2(2, 4)
	s._inner = PanelContainer.new()
	s._inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s._inner.add_theme_stylebox_override("panel", style)
	s._inner.add_child(content)
	s._inner.rotation_degrees = lean
	s.add_child(s._inner)
	s._inner.minimum_size_changed.connect(s._fit)
	s.resized.connect(s._fit)
	s._fit()
	return s


func _ready() -> void:
	_fit()


func _fit() -> void:
	var need := _inner.get_combined_minimum_size()
	custom_minimum_size = need
	_inner.size = need
	_inner.pivot_offset = need / 2.0
	_inner.position = (size - need) / 2.0
