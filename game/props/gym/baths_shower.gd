extends Prop
## A shower on the wall. Every handle works. Hot water steams and fogs the mirror.

@export var private := false
@export var running := false

const HEAD := Vector3(0, 2.12, 0.36)

var _rain: MeshInstance3D
var _falling: ShaderMaterial
var _steam: MultiMeshInstance3D
var _noise: AudioStreamPlayer3D
var _lever: Node3D
var _tap: Interactable
var _drops: Tween


func _ready() -> void:
	remember()
	_lever = pivot(Vector3(0, 1.16, 0.075))
	var made := BowlingAssembly.new()
	made.cylinder(0.026, 0.03, Vector3.ZERO, "chrome", Vector3(90, 0, 0))
	made.rounded(Vector3(0.022, 0.12, 0.016), 0.006, Vector3(0, -0.05, 0.022), "chrome")
	made.cylinder(0.008, 0.002, Vector3(0, 0, 0.016), "#c8402a r0.4", Vector3(90, 0, 0))
	part(made.build(), Vector3.ZERO, _lever)
	_noise = loop("loop_hotel_shower", Vector3(0, 0.9, 0.4), -10.0, 13.0)
	_tap = handle("", Vector3(0.24, 0.3, 0.16), Vector3(0, 1.14, 0.08), func(_player: Player) -> void: _turn(not running))
	_turn(running, true)


func capture() -> Variant:
	return running


func restore(state: Variant) -> void:
	_turn(bool(state), true)


func _turn(now: bool, instant := false) -> void:
	running = now
	_tap.prompt = "Turn off the shower" if now else "Turn on the shower"
	if now and _rain == null:
		_make_water()
	if _drops != null:
		_drops.kill()
	if now:
		FloorManager.when_complete(_noise.play)
		_rain.show()
		_steam.show()
	else:
		_noise.stop()
	FloorManager.when_complete(GymBaths.warm.bind(self, now))
	if instant:
		_lever.rotation.z = -1.9 if now else 0.0
		_pour(1.0 if now else 0.0)
		return
	sound("hotel_tap_squeak", Vector3(0, 1.16, 0.1), -14.0, 1.15 if now else 0.95)
	create_tween().tween_property(_lever, "rotation:z", -1.9 if now else 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	if _rain != null:
		_drops = create_tween()
		_drops.tween_method(_pour, 0.0 if now else 1.0, 1.0 if now else 0.0, 0.45 if now else 1.6)


func _pour(level: float) -> void:
	if _rain == null:
		return
	_falling.set_shader_parameter("level", level * 1.1)
	GymBaths.set_steam(_steam, level)
	_rain.visible = level > 0.01


func _make_water() -> void:
	_falling = GymBaths.shader("rain", {"waves": GymBaths.picture("waves")})
	var cones := SurfaceTool.new()
	cones.begin(Mesh.PRIMITIVE_TRIANGLES)
	cones.set_material(_falling)
	for ring: Vector2 in [Vector2(0.06, 0.25), Vector2(0.045, 0.17), Vector2(0.02, 0.08)]:
		for i: int in 14:
			var a := TAU * i / 14.0 + ring.x * 20.0
			var b := TAU * (i + 1) / 14.0 + ring.x * 20.0
			var corners: Array[Array] = [[a, 0.0], [b, 0.0], [b, 1.0], [a, 0.0], [b, 1.0], [a, 1.0]]
			for corner: Array in corners:
				var angle: float = corner[0]
				var down: float = corner[1]
				var out := lerpf(ring.x, ring.y, down)
				cones.set_uv(Vector2((angle - ring.x * 20.0) / TAU, down))
				cones.add_vertex(Vector3(cos(angle) * out, -down * (HEAD.y - 0.02), sin(angle) * out + down * 0.22))
	_rain = part(cones.commit(), HEAD)
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_steam = GymBaths.steam(self, Vector3(0, 0.1, 0.55), Vector3(0.9, 2.3, 0.9), 8, {"strength": 0.22, "card": 1.0, "speed": 0.2})
