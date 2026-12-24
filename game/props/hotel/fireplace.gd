class_name HotelFireplace
extends Prop
## A coal fire that somebody keeps in. Stirring it wakes it up for a while.
## The origin is on the floor at the wall, facing the room.

const FLAMES := 9
const REACH := 15.0

@export var energy := 0.9

var _flames: Array[Node3D] = []
var _light: OmniLight3D
var _crackle: AudioStreamPlayer3D
var _roar := 0.0
var _time := 0.0


func _ready() -> void:
	for i: int in FLAMES:
		var root := pivot(Vector3((i - (FLAMES - 1) / 2.0) * 0.075, 0.33, 0.13 + 0.05 * (i % 3)))
		for layer: Array in [[1.0, "#ff6a10 g1.0 a0.5"], [0.6, "#ffb040 g1.3 a0.75"]]:
			var wide: float = 0.075 * layer[0]
			var tall: float = 0.46 * layer[0]
			var flame := lathe([Vector2(0, 0), Vector2(wide * 0.8, tall * 0.12), Vector2(wide, tall * 0.28), Vector2(wide * 0.6, tall * 0.6), Vector2(0, tall)], Vector3.ZERO, layer[1], root)
			flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flames.append(root)
	_light = lamp(Vector3(0, 0.55, 0.65), Color(1, 0.55, 0.22), energy, 3.8)
	_crackle = loop("loop_hotel_fire", Vector3(0, 0.4, 0.2), -8.0, 12.0)
	handle("Stir the fire", Vector3(0.9, 0.75, 0.1), Vector3(0, 0.5, 0.5), _stir)
	HotelPaper.every(self, 0.5, _look_after)
	_look_after()


func _look_after() -> void:
	var near := HotelPaper.is_near(self, REACH)
	set_process(near)
	if near != _crackle.playing:
		_crackle.playing = near


func _process(delta: float) -> void:
	_time += delta
	_roar = maxf(_roar - delta / 25.0, 0.0)
	var lively := 0.75 + _roar * 0.45
	for i: int in FLAMES:
		var lick := 0.8 + 0.2 * sin(_time * (5.0 + i % 4) + i * 1.9) + 0.1 * sin(_time * 13.0 + i * 4.1)
		var middle := 1.0 - 0.45 * absf(i - (FLAMES - 1) / 2.0) / (FLAMES / 2.0)
		_flames[i].scale = Vector3(1.0, maxf(lick, 0.15) * middle * lively, 1.0)
		_flames[i].rotation.z = 0.12 * sin(_time * 3.0 + i)
	_light.light_energy = energy * lively * (0.9 + 0.08 * sin(_time * 9.0) + 0.06 * sin(_time * 23.0))


func _stir(_player: Player) -> void:
	_roar = 1.0
	sound("crack", Vector3(0, 0.4, 0.3), -8.0, 0.6)
	sound("hotel_case", Vector3(0, 0.4, 0.3), -14.0, 0.6)
