class_name D90Planetary
extends Prop
## A small model of the planets. A push sets them turning, the inner ones faster, and they run down slowly.

const RATES: Array[float] = [2.4, 1.6, 1.0, 0.62, 0.30]
const PUSH := 1.5
const MOST := 4.0

var speed := 0.0

var _arms: Array[MeshInstance3D] = []


func _ready() -> void:
	var hall := D90Hall.of(self)
	var paint := hall.gold()
	hall.put("planetary", paint, Vector3.ZERO, self)
	for i: int in RATES.size():
		var arm := hall.put("planet_%d" % i, paint, Vector3.ZERO, self)
		arm.rotation.y = i * 2.1 + 0.6
		_arms.append(arm)
	scale = Vector3.ONE * 1.25
	handle("Turn the planets", Vector3(1.6, 0.8, 1.6), Vector3(0, 1.3, 0), func(_player: Player) -> void:
		speed = minf(speed + PUSH, MOST)
		sound("d90_ratchet", Vector3(0, 1.2, 0), -8.0))


func _process(delta: float) -> void:
	if speed <= 0.0:
		return
	speed = maxf(speed - delta * (0.10 + speed * 0.12), 0.0)
	for i: int in _arms.size():
		_arms[i].rotation.y += RATES[i] * speed * delta


func angle_of(i: int) -> float:
	return _arms[i].rotation.y
