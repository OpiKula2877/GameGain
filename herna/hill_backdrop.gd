class_name HillBackdrop
extends Node3D
## Louka na kopci za soumraku, společné pozadí her, které se hrají jen na mapě Kopec.
## Slunce svítí divákovi přes rameno, aby figurky nestály zády ke světlu.

var _luck := RandomNumberGenerator.new()


## free(x, z) řekne, kde smí růst tráva. area je část louky, na kterou je vidět zblízka.
func _init(area: Rect2, tufts := 5000, free := Callable()) -> void:
	_luck.seed = 11
	Look.add_evening(self, 0.007)
	for sun: DirectionalLight3D in find_children("*", "DirectionalLight3D", false, false):
		if sun.shadow_enabled:
			sun.look_at_from_position(Vector3(-0.6, 0.72, 0.62), Vector3.ZERO)
			sun.light_energy = 1.9
	Look.plate(self, "trava", Vector2(140, 110), 0.42, Color(0.74, 0.86, 0.6))
	if tufts > 0:
		add_child(Ground.meadow(area, tufts, free if free.is_valid() else func(_x: float, _z: float) -> bool: return true, _luck))


## Les v pozadí: pás stromů mezi dvěma hloubkami.
func forest(from_z: float, to_z: float, half_width: float, count: int) -> void:
	for i in count:
		var x := lerpf(-half_width, half_width, (i + _luck.randf()) / count)
		Look.add(self, "jedle" if _luck.randf() < 0.6 else "strom", Vector3(x, 0, _luck.randf_range(to_z, from_z)),
				_luck.randf() * TAU, _luck.randf_range(1.5, 2.6))


## Rozestaví věci: [model, x, z, natočení, velikost].
func put(things: Array) -> void:
	for t: Array in things:
		Look.add(self, t[0], Vector3(t[1], 0, t[2]), t[3], t[4])


func fence(from: Vector3, to: Vector3, size := 1.0) -> void:
	var length := from.distance_to(to)
	var count := maxi(1, roundi(length / (1.08 * size)))
	var way := (to - from).normalized()
	for i in count:
		Look.add(self, "plot", from + way * length * (i + 0.5) / count, atan2(-way.z, way.x), size)
