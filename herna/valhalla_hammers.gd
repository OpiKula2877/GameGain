class_name ValhallaHammers
extends EstateStars
## Znamení aktivity ve Valhale: zlatá Thorova kladiva. Chovají se stejně jako hvězdy na sídlišti.

## Kladivo uhne z výhledu na figurku, kterou má kamera zblízka.
const CLOSE_UP := 12.0
const CLEAR := 1.3


func _make() -> Node3D:
	var hammer := Look.shadowless(Look.model("valhala_kladivo"))
	hammer.set_meta("decor", "kladivo")
	return hammer


func _occupied(home: Vector3) -> bool:
	if super(home):
		return true
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var eye := camera.global_position
	return _pawns.any(func(p: Pawn) -> bool:
		var face := p.position + Vector3(0, 0.7, 0)
		return eye.distance_to(face) < CLOSE_UP and Geometry3D.get_closest_point_to_segment(home, eye, face).distance_to(home) < CLEAR)
