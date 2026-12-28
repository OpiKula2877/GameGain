class_name NeonBox
extends StyleBox
## Rám z neonové trubice na tmavé desce. Zhasnutý jen matně prosvítá.

const TUBE := 4
const INSET := 5.0

var _board := StyleBoxFlat.new()
var _halo := StyleBoxFlat.new()
var _tube := StyleBoxFlat.new()
var _core := StyleBoxFlat.new()


static func create(color: Color, fill := Ui.NIGHT, radius := 18, pad := 20, lit := true) -> NeonBox:
	var box := NeonBox.new()
	box.set_content_margin_all(pad)
	box._board.bg_color = fill
	box._board.set_corner_radius_all(radius)
	box._board.set_border_width_all(3)
	box._board.border_color = Ui.INK
	box._board.shadow_size = 18 if lit else 4
	box._board.shadow_color = Color(color, 0.3) if lit else Color(Ui.INK, 0.6)
	var inner := maxi(radius - 4, 0)
	for part: Array in [[box._halo, 12, Color(color, 0.16)], [box._tube, TUBE, color if lit else color.lerp(Ui.NIGHT, 0.62)],
			[box._core, 1, color.lerp(Color.WHITE, 0.65)]]:
		var s: StyleBoxFlat = part[0]
		s.draw_center = false
		s.set_corner_radius_all(inner)
		s.set_border_width_all(part[1])
		s.border_color = part[2]
	if not lit:
		box._halo = null
		box._core = null
	return box


func _draw(to: RID, rect: Rect2) -> void:
	_board.draw(to, rect)
	var line := rect.grow(-INSET)
	if _halo:
		_halo.draw(to, rect.grow(-1.0))
	_tube.draw(to, line)
	if _core:
		_core.draw(to, line.grow(-1.0))
