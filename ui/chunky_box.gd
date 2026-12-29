class_name ChunkyBox
extends StyleBox
## Tlustá plastová klávesa: barevná plocha na tmavším soklu. Stisknutá se do něj zamáčkne.

const LIFT := 9.0

var _down := false
var _base := StyleBoxFlat.new()
var _side := StyleBoxFlat.new()
var _face := StyleBoxFlat.new()


static func create(color: Color, down := false, radius := 18, pad := 14) -> ChunkyBox:
	var box := ChunkyBox.new()
	box._down = down
	box.content_margin_left = pad
	box.content_margin_right = pad
	box.content_margin_top = pad * 0.6 + (LIFT - 2.0 if down else 0.0)
	box.content_margin_bottom = pad * 0.6 + (2.0 if down else LIFT)
	for part: Array in [[box._base, Ui.INK, radius + 3], [box._side, color.darkened(0.45), radius], [box._face, color, radius]]:
		part[0].bg_color = part[1]
		part[0].set_corner_radius_all(part[2])
	box._face.border_width_top = 3
	box._face.border_color = color.lerp(Color.WHITE, 0.12 if down else 0.4)
	return box


func _draw(to: RID, rect: Rect2) -> void:
	_base.draw(to, rect)
	var body := rect.grow(-3.0)
	_side.draw(to, body)
	body.size.y -= LIFT
	if _down:
		body.position.y += LIFT - 2.0
	_face.draw(to, body)
