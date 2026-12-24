extends Prop
## The end of the passage, which never seems to get nearer, and the light that
## runs along its walls. The origin is on the floor at the far end.

const LONG := 13.5
const COLORS: Array[Color] = [Color(0.25, 0.75, 1.0), Color(1.0, 0.3, 0.55), Color(1.0, 0.72, 0.2), Color(0.4, 1.0, 0.6), Color(0.6, 0.4, 1.0)]

var _light: ShaderMaterial
var _lamps: Array[OmniLight3D] = []
var _hum: AudioStreamPlayer3D
var _time := 0.0


func _ready() -> void:
	_light = Blocks.material("white_room_light") as ShaderMaterial
	var end := get_node(^"Box1") as MeshInstance3D
	var far := ShaderMaterial.new()
	far.shader = load("res://game/props/white_room/far_point.gdshader") as Shader
	end.material_override = far
	for i: int in 3:
		_lamps.append(lamp(Vector3(0, 1.9, 2.0 + i * 4.6), Color.WHITE, 0.75, 5.5))
	_hum = loop("loop_white_room_passage", Vector3(0, 1.6, 5.0), -9.0, 16.0)
	_hum.play()


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return
	var at := to_local(player.global_position)
	var inside := absf(at.x) < 1.9 and at.z > -0.5 and at.z < LONG + 2.0
	for one: OmniLight3D in _lamps:
		one.visible = absf(at.x) < 8.0
	if not inside and absf(at.x) > 3.0:
		return
	_time += delta
	for i: int in _lamps.size():
		var turn := fposmod(_time * 0.22 + i * 1.3, COLORS.size())
		_lamps[i].light_color = COLORS[int(turn)].lerp(COLORS[(int(turn) + 1) % COLORS.size()], fposmod(turn, 1.0))
	# Deeper in, it runs lower and louder.
	var deep := clampf(1.0 - at.z / LONG, 0.0, 1.0)
	_hum.pitch_scale = lerpf(1.0, 0.8, deep)
	_hum.volume_db = lerpf(-13.0, -6.0, deep)
