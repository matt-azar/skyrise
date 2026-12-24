class_name HotelFireplace
extends Prop
## A coal fire that somebody keeps in. Stirring it wakes it up for a while.
## The origin is on the floor at the wall, facing the room.

const REACH := 15.0

@export var energy := 0.9

var _looks: Array[ShaderMaterial] = []
var _light: OmniLight3D
var _crackle: AudioStreamPlayer3D
var _roar := 0.0
var _time := 0.0


func _ready() -> void:
	HotelFlames.kindle(self)
	_looks = HotelFlames.lay(self, Vector3(0, 0.33, 0.17), Vector2(0.72, 0.62))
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
	var lively := 0.85 + _roar * 0.4
	for look: ShaderMaterial in _looks:
		look.set_shader_parameter(&"strength", lively)
	_light.light_energy = energy * lively * (0.9 + 0.08 * sin(_time * 9.0) + 0.06 * sin(_time * 23.0))


func _stir(_player: Player) -> void:
	_roar = 1.0
	sound("crack", Vector3(0, 0.4, 0.3), -8.0, 0.6)
	sound("hotel_case", Vector3(0, 0.4, 0.3), -14.0, 0.6)
