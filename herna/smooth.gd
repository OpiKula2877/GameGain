class_name Smooth
## Plynulé dojíždění k cíli, které vypadá stejně při každé snímkové frekvenci.
## speed: 4 líně, 10 svižně, 20 skoro hned.


static func num(from: float, to: float, speed: float, delta: float) -> float:
	return lerpf(from, to, 1.0 - exp(-speed * delta))


static func vec(from: Vector3, to: Vector3, speed: float, delta: float) -> Vector3:
	return from.lerp(to, 1.0 - exp(-speed * delta))


static func angle(from: float, to: float, speed: float, delta: float) -> float:
	return lerp_angle(from, to, 1.0 - exp(-speed * delta))
