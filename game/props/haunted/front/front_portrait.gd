class_name HauntedFrontPortrait
extends Prop
## One of the family, in a heavy frame. The eyes follow the player. Who they
## are and where their eyes are is in data/haunted_front.json. The origin is
## the middle of the picture, on the wall.

const FOLDER := "res://art/pictures/haunted/front_"
const REACH := 11.0

@export var who := "josiah"
@export var tall := 0.95
@export var dark := false
## Degrees it hangs crooked, until somebody straightens it.
@export var tilt := 0.0
## Hangs where nobody can stand in front of it, so it is only named, not studied.
@export var aloof := false

var gaze := Vector2.ZERO

var _hung: Node3D
var _canvas: MeshInstance3D
var _straight := true


func _ready() -> void:
	var facts: Dictionary = HauntedFrontKit.data().portraits[who]
	var size := Vector2(tall * float(facts.shape), tall)
	_hung = pivot(Vector3.ZERO)
	part(HauntedFrontKit.frame(size, "haunted_wood" if dark else "haunted_brass", clampf(tall, 0.75, 1.5)), Vector3.ZERO, _hung)
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = _paint(facts)
	_canvas = part(quad, Vector3(0, 0, 0.012), _hung)
	var reach := Vector3(size.x + 0.15, size.y + 0.15, 0.06)
	if aloof:
		handle("Look at the portrait", reach, Vector3(0, 0, 0.03), func(_by: Player) -> void:
			Captions.say(self, String(facts.title))
			_level())
	else:
		var look := station("Look at the portrait", String(facts.title), reach, Vector3(0, 0, 0.03),
				Vector3(0, 0.05, maxf(0.7, tall * 0.95)), Vector3.ZERO)
		look.used.connect(func(_by: Player) -> void: _level())
	if tilt != 0.0:
		_straight = false
		_hung.rotation_degrees.z = tilt
		HauntedHouse.behind_back(self, 70.0, Vector3.ZERO, func() -> void:
			_straight = false
			_hung.rotation_degrees.z = tilt)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := to_local(camera.global_position)
	var wanted := Vector2.ZERO
	if eye.length() < REACH and eye.z > 0.05:
		wanted = Vector2(clampf(eye.x / eye.z * 0.85, -1.0, 1.0), clampf(-eye.y / eye.z * 0.6, -1.0, 1.0))
	if wanted.distance_to(gaze) < 0.004:
		return
	gaze = gaze.lerp(wanted, 1.0 - exp(-5.0 * delta))
	_canvas.set_instance_shader_parameter(&"gaze", gaze)


func _level() -> void:
	if not _straight:
		_straight = true
		create_tween().tween_property(_hung, ^"rotation:z", 0.0, 0.5).set_trans(Tween.TRANS_SINE)


func _paint(facts: Dictionary) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = load("res://game/props/haunted/front/front_portrait.gdshader") as Shader
	paint.set_shader_parameter(&"picture", load(FOLDER + who + ".jpg"))
	var eyes: Array = facts.eyes
	var at := Vector4(-1, -1, -1, -1)
	if eyes.size() > 0:
		at.x = eyes[0][0]
		at.y = eyes[0][1]
	if eyes.size() > 1:
		at.z = eyes[1][0]
		at.w = eyes[1][1]
	paint.set_shader_parameter(&"eyes", at)
	paint.set_shader_parameter(&"reach", Vector2(float(facts.reach), float(facts.reach) * 0.55 * float(facts.shape)))
	return paint
