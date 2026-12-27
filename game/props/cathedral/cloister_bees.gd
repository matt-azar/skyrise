extends Prop
## Two straw hives. The bees give honey, and the wax for the altar candles.

const FLIERS := 11
const HOMES: Array[Vector3] = [Vector3(-0.34, 0.64, 0.19), Vector3(0.28, 0.63, 0.17)]

var _hum: AudioStreamPlayer3D
var _fliers: MultiMeshInstance3D
var _time := 0.0
var _near := false
var _said := 0


func _ready() -> void:
	_hum = loop("loop_rome_brutus_bees", Vector3(0, 0.8, 0), -16.0, 5.5)
	handle("Listen to the bees", Vector3(1.1, 0.46, 0.44), Vector3(-0.05, 0.8, 0), _listen)
	var jar := BowlingAssembly.new()
	jar.lathe([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.042, 0.02), Vector2(0.04, 0.07), Vector2(0.032, 0.082), Vector2(0, 0.082)], Vector3.ZERO, "#c07a18 r0.12")
	jar.lathe([Vector2(0.036, 0), Vector2(0.041, 0.002), Vector2(0.041, 0.018), Vector2(0, 0.022)], Vector3(0, 0.08, 0), "#d9cfb8 r0.9")
	part(jar.build(), Vector3(0.58, 0.55, 0.12))
	handle("Taste the honey", Vector3(0.14, 0.18, 0.16), Vector3(0.58, 0.62, 0.14), func(_player: Player) -> void:
		sound("slurp", Vector3(0.6, 0.7, 0.2), -16.0, 1.2)
		Captions.say(self, "It tastes of lavender."))
	_fliers = MultiMeshInstance3D.new()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	var dot := SphereMesh.new()
	dot.radius = 0.006
	dot.height = 0.009
	dot.radial_segments = 6
	dot.rings = 3
	dot.material = Blocks.material("#3a2812 r0.7")
	many.mesh = dot
	many.instance_count = FLIERS
	_fliers.multimesh = many
	_fliers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fliers.custom_aabb = AABB(Vector3(-1.2, 0.4, -0.4), Vector3(2.4, 1.2, 2.0))
	add_child(_fliers)
	_fliers.hide()


func _listen(_player: Player) -> void:
	Captions.say(self, ["The hive is warm, and the hum is steady.", "Their wax is used for the altar candles."][_said % 2])
	_said += 1
	var swell := create_tween()
	swell.tween_property(_hum, ^"volume_db", -5.0, 0.8)
	swell.tween_interval(1.6)
	swell.tween_property(_hum, ^"volume_db", -16.0, 1.5)


func _process(delta: float) -> void:
	var near := CathedralCloister.near(self, 6.0)
	if near != _near:
		_near = near
		_fliers.visible = near
		if near:
			_hum.play()
		else:
			_hum.stop()
	if not near:
		return
	_time += delta
	for i: int in FLIERS:
		var t := _time * (0.5 + 0.07 * i) + i * 2.1
		var out := 0.5 - 0.5 * cos(t)
		var at := HOMES[i % 2] + Vector3(sin(t * 1.7 + i) * 0.5, 0.12 + 0.3 * sin(t * 1.3 + i * 0.7), 0.35 + 0.45 * absf(sin(t * 0.9))) * out
		at += Vector3(sin(_time * 21.0 + i), cos(_time * 17.0 + i * 2.0), 0) * 0.006
		_fliers.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
