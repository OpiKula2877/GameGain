class_name Counter
extends HBoxContainer
## Ikona s číslem: prachy, Palice, potahy. Změna čísla krátce poskočí.

var value := 0:
	set(v):
		var changed := v != value
		value = v
		_number.text = prefix + str(v)
		if changed and is_inside_tree():
			Ui.pop(_number)
var prefix := "":
	set(v):
		prefix = v
		_number.text = prefix + str(value)

var _number: Label


static func create(icon: String, n: int, size := 34.0, color := Ui.CREAM) -> Counter:
	var c := Counter.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_theme_constant_override("separation", int(size * 0.18))
	var p := Ui.picture(icon, size)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.add_child(p)
	c._number = Ui.number("0", int(size * 0.76), color)
	c.add_child(c._number)
	c.value = n
	return c
