class_name HokejbalGoal
extends Node3D
## Branka ze dvou popelnic, koštěte a sítě. Po gólu nadskočí a síť se vyboulí.

var _bins: Array[Node3D] = []
var _net: Node3D
var _light: OmniLight3D
var _jump := 0.0
var _bulge := 0.0


## player je hráč, který branku hájí, a má na popelnicích svoji barvu.
func _init(player: int) -> void:
	var side := -1.0 if player == 0 else 1.0
	position.x = side * HokejbalRink.HALF.x
	rotation.y = PI if player == 0 else 0.0
	_net = Look.add(self, "hokejbal_sit")
	for z: float in [-1.0, 1.0]:
		var bin := Look.add(self, "hokejbal_popelnice", Vector3(0, 0, z * (HokejbalRink.MOUTH + HokejbalRink.POST)), z * 0.6 - PI / 2.0)
		Look.paint(bin, Ui.PLAYER[player])
		_bins.append(bin)
	_light = OmniLight3D.new()
	_light.light_color = Ui.PLAYER[1 - player]
	_light.light_energy = 0.0
	_light.omni_range = 6.0
	_light.position = Vector3(0.2, 1.8, 0)
	add_child(_light)


func celebrate() -> void:
	_jump = 1.6
	_bulge = 1.0


func _process(delta: float) -> void:
	_jump = maxf(0.0, _jump - delta)
	_bulge = maxf(0.0, _bulge - delta * 1.8)
	_net.scale.x = 1.0 + sin(_bulge * PI * 3.0) * _bulge * 0.45
	_light.light_energy = _jump * (3.0 + 2.5 * sin(_jump * 24.0))
	for i in 2:
		var hop := absf(sin(_jump * 7.0 + i * 0.8)) * minf(_jump, 1.0)
		_bins[i].position.y = hop * 0.45
		_bins[i].rotation.x = sin(_jump * 17.0 + i) * 0.22 * minf(_jump, 1.0)
