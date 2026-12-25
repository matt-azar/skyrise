class_name D93Wheel
extends Prop
## The light nearest to whoever comes: Peter Damian, who answers by turning "like a swift millstone".
## It turns faster when somebody stands near. Touch it, and small flames come down the ladder,
## "from step to step descending and revolving", and gather round it.

const WHEEL := preload("res://game/props/finale/paradiso/d93_wheel.gdshader")
const HIGH := 1.75
const FLAMES := 36
const STAY := 26.0 ## Seconds that the flames remain.

var speed := 0.25
var gathered := 0.0 ## 0 on the ladder, 1 all round it.

var _paint := ShaderMaterial.new()
var _turn := 0.0
var _left := 0.0
var _flames: FinaleSouls
var _ladder: Vector3


func _ready() -> void:
	_paint.shader = WHEEL
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	var disc := part(quad, Vector3(0, HIGH, 0))
	disc.material_override = _paint
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.rotation = Vector3(-0.30, 0, 0.12)
	add_child(FinaleSouls.one(Vector3(0, HIGH, 0), Color("#ffe2a0"), 0.95))
	handle("Touch the light", Vector3(1.1, 1.1, 0.6), Vector3(0, HIGH, 0), func(_player: Player) -> void: wake())
	_ladder = Vector3(-position.x, 0, -position.z).rotated(Vector3.UP, -rotation.y)
	var places: Array[Vector3] = []
	for i: int in FLAMES:
		places.append(_place(i, 0.0))
	_flames = FinaleSouls.crowd(places, Color("#ffcf80"), 0.24)
	_flames.value(&"drift", 0.03)
	_flames.roam(Vector3(0, 6, 0), 26.0)
	_flames.visible = false
	add_child(_flames)


func wake() -> void:
	_left = STAY


func _place(i: int, t: float) -> Vector3:
	var own := clampf(t * 1.9 - float(i) / FLAMES * 0.9, 0.0, 1.0)
	# First down the ladder in a spiral, then over the floor, and into three rings.
	var spin := i * 2.4 + own * 13.0
	var down := _ladder + Vector3(sin(spin) * 1.2, lerpf(24.0 + (i % 7), 2.4, smoothstep(0.0, 0.62, own)), cos(spin) * 1.2)
	var row := i % 3
	var pace: float = [0.22, -0.16, 0.11][row]
	var a := TAU * i / FLAMES * 3.0 + _turn * pace
	var round_ := Basis.from_euler(Vector3(-0.30, 0, 0.12)) * Vector3(cos(a), sin(a), 0) * (1.35 + 0.42 * row) + Vector3(0, HIGH + 0.25, 0)
	return down.lerp(round_, smoothstep(0.55, 1.0, own))


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var near := player != null and to_local(player.global_position).length() < 5.0
	_left = maxf(_left - delta, 0.0)
	speed = lerpf(speed, 7.5 if _left > 0.0 else 1.6 if near else 0.25, 1.0 - exp(-1.1 * delta))
	_turn += speed * delta
	gathered = move_toward(gathered, 1.0 if _left > 0.0 else 0.0, delta / (7.0 if _left > 0.0 else 5.0))
	_paint.set_shader_parameter(&"turned", _turn)
	_paint.set_shader_parameter(&"speed", speed)
	_flames.visible = gathered > 0.0
	if _flames.visible:
		for i: int in FLAMES:
			_flames.put(i, _place(i, gathered))
		_flames.value(&"shown", smoothstep(0.0, 0.12, gathered))
