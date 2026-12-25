class_name B16Geryon
extends Node3D
## Geryon, a just man's face, two furred paws, and a painted
## trunk that follows its head along a way through the air. tools/finale/b16_beasts.py carves the parts.
##
## `take(way)` gives it a new way, which begins where the old one ended. It goes along that at `speed`.

const SHADER := preload("res://game/props/finale/inferno/b16_geryon.gdshader")
const BONES := 32 # One each meter from FRONT back, as in the shader.
const FRONT := 3.0
const STEP := 0.5 # Meters between two places of a way.
const NECK := Vector3(0, 0.34, 2.45)
const ARM := Vector3(0.92, -0.18, 0.42)
const SEAT := -1.15 ## The rider sits this far behind the breast,
const EYES := 2.0 ## with the eyes this high over the middle of the trunk.
const LEANS := 0.95 # Radians at most.

## Meters along the way, and meters a second.
var at := 0.0
var speed := 0.0
## From 0, lying on the air with its paws on the rock, to 1, swimming.
var swims := 1.0
## Where the face turns, in radians to the left.
var glance := 0.0
## Lying beside the ledge above, rather than beside the shelf below.
var position_top := true

var _way := PackedVector3Array()
var _leans := PackedFloat32Array()
var _was := 0.0
var _time := 0.0
var _skin := ShaderMaterial.new()
var _head: Node3D
var _arms: Array[Node3D] = []


func _ready() -> void:
	var scene := B16Scene.of(self)
	scene.fire(_skin)
	_skin.shader = SHADER
	var trunk := MeshInstance3D.new()
	trunk.mesh = B16Plan.model("geryon_body")
	trunk.material_override = _skin
	trunk.custom_aabb = AABB(Vector3(-90, -210, -220), Vector3(180, 260, 260))
	add_child(trunk)
	_head = _part("geryon_head", _hide(Color("#7a6556"), Color("#33261d")))
	_head.scale = Vector3.ONE * 0.94
	for side: float in [1.0, -1.0]:
		var arm := _part("geryon_arm", _hide(Color("#1c1410"), Color("#49341f")))
		arm.set_meta(&"side", side)
		_arms.append(arm)


func _hide(color: Color, second: Color) -> ShaderMaterial:
	var material := B16Scene.of(self).stone("", true)
	material.set_shader_parameter(&"color", color)
	material.set_shader_parameter(&"second", second)
	material.set_shader_parameter(&"rim", 0.05)
	return material


func _part(model: String, material: Material) -> Node3D:
	var pivot := Node3D.new()
	add_child(pivot)
	# As a crowd of one, for the shader takes the light from there.
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = B16Plan.model(model)
	many.instance_count = 1
	many.set_instance_transform(0, Transform3D.IDENTITY)
	many.set_instance_custom_data(0, Color(1, 1, 0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(node)
	return pivot


## Lies along a way at once, with its breast `from` meters along it.
func lie(way: PackedVector3Array, from: float) -> void:
	_way = way
	_lean()
	at = from
	_was = at


## Goes on along another way, that begins where this one ends or anywhere near.
func take(way: PackedVector3Array) -> void:
	var here := floori(at / STEP)
	var kept := _way.slice(maxi(0, here - 70), here + 1)
	at = (kept.size() - 1) * STEP + fmod(at, STEP)
	# The old end and the new beginning run into each other.
	var joined := kept.duplicate()
	var shift := kept[-1] - way[0]
	for i: int in range(1, way.size()):
		joined.append(way[i] + shift * (1.0 - smoothstep(0.0, 24.0, i)))
	_way = joined
	_lean()
	_was = at


## Meters left to the end of the way.
func left() -> float:
	return (_way.size() - 1) * STEP - FRONT - at


func length() -> float:
	return (_way.size() - 1) * STEP - FRONT


## Straight on past the end, so that the head has somewhere to be.
static func way_through(points: Array[Vector3]) -> PackedVector3Array:
	var curve := Curve3D.new()
	curve.bake_interval = 0.2
	for i: int in points.size():
		var before := points[maxi(i - 1, 0)]
		var after := points[mini(i + 1, points.size() - 1)]
		var along := (after - before).normalized()
		var back := points[i].distance_to(before) / 3.0
		var on := points[i].distance_to(after) / 3.0
		curve.add_point(points[i], -along * back, along * on)
	var result := PackedVector3Array()
	var whole := curve.get_baked_length()
	for i: int in floori(whole / STEP) + 1:
		result.append(curve.sample_baked(i * STEP, true))
	var on_ := (result[-1] - result[-2]).normalized() * STEP
	for i: int in ceili(FRONT / STEP):
		result.append(result[-1] + on_)
	return result


## How far it leans into each turn.
func _lean() -> void:
	var raw := PackedFloat32Array()
	raw.resize(_way.size())
	for i: int in _way.size():
		var a := _way[maxi(i - 6, 0)]
		var c := _way[mini(i + 6, _way.size() - 1)]
		var one := _way[i] - a
		var two := c - _way[i]
		if one.length() > 0.5 and two.length() > 0.5:
			var turn := Vector2(one.x, one.z).angle_to(Vector2(two.x, two.z))
			raw[i] = clampf(turn / maxf(one.length(), 1.0) * 18.0, -LEANS, LEANS)
	_leans.resize(raw.size())
	var sum := 0.0
	var wide := 14
	for i: int in raw.size() + wide:
		sum += raw[i] if i < raw.size() else 0.0
		if i > wide * 2:
			sum -= raw[i - wide * 2 - 1]
		if i >= wide:
			_leans[i - wide] = sum / (wide * 2 + 1)


func place_at(along: float) -> Vector3:
	if along < 0.0: # Straight on before the beginning.
		return _way[0] + (_way[0] - _way[1]) * (-along / STEP)
	var f := clampf(along / STEP, 0.0, _way.size() - 1.001)
	return _way[int(f)].lerp(_way[int(f) + 1], f - int(f))


## Where a part of it is, `z` meters before the breast: -Z is behind. In this node's space.
func frame(z: float, along := at) -> Transform3D:
	var here := place_at(along + z)
	var way := (place_at(along + z + 0.8) - place_at(along + z - 0.8)).normalized()
	var f := clampf((along + z) / STEP, 0.0, _leans.size() - 1.0)
	var lean := _leans[int(f)] * swims
	var side := Vector3.UP.cross(way)
	side = side.normalized() if side.length() > 0.05 else Vector3.RIGHT
	var up := way.cross(side)
	return Transform3D(Basis(side, up, way).rotated(way, lean), here)


## The breast rises and falls with each stroke.
func _heave() -> float:
	return sin(_time * 1.9) * 0.10 * swims + sin(_time * 0.7) * 0.04


## Where the rider's eyes are, in the space of this node.
func seat(along := at) -> Transform3D:
	var here := frame(SEAT, along)
	here.origin += here.basis.y * EYES + Vector3.UP * _heave()
	return here


func _physics_process(delta: float) -> void:
	_was = at
	at = minf(at + speed * delta, length())


## Meters along the way, between two steps.
func seen_at() -> float:
	return lerpf(_was, at, Engine.get_physics_interpolation_fraction())


func _process(delta: float) -> void:
	if not visible or _way.is_empty():
		return
	_time += delta
	var here := seen_at()
	var spine := PackedVector3Array()
	var ups := PackedVector3Array()
	var heave := Vector3.UP * _heave()
	for i: int in BONES:
		var z := FRONT - i
		var bone := frame(z, here)
		# "And that extended like an eel he moved."
		var loose := smoothstep(-2.0, -20.0, z)
		var wave := sin(z * 0.42 + _time * lerpf(0.9, 3.4, swims)) * loose * lerpf(0.7, 1.7, swims)
		var lift := sin(z * 0.31 + _time * 1.3 + 1.0) * loose * 0.8 + smoothstep(-15.0, -25.0, z) * 1.6 * (1.0 - swims)
		spine.append(bone.origin + bone.basis.x * wave + bone.basis.y * lift + heave * (1.0 - loose))
		ups.append(bone.basis.y)
	_skin.set_shader_parameter(&"spine", spine)
	_skin.set_shader_parameter(&"ups", ups)
	var front := frame(1.6, here)
	_head.transform = Transform3D(front.basis * Basis.from_euler(Vector3(0.14 + 0.05 * sin(_time * 1.9 + 0.6), glance, 0)), front * (NECK - Vector3(0, 0, 1.6)) + heave).scaled_local(Vector3.ONE * 0.94)
	var breast := frame(0.0, here)
	for arm: Node3D in _arms:
		var side := float(arm.get_meta(&"side"))
		var beat := _time * 1.9 + (0.0 if side > 0.0 else 0.7)
		# "And with his paws drew to himself the air": out ahead, and down and back.
		var reach := lerpf(0.10, -0.25 + 0.62 * sin(beat), swims)
		var spread := lerpf(0.12, 0.18 + 0.22 * cos(beat), swims)
		arm.transform = Transform3D(breast.basis * Basis.from_euler(Vector3(reach, spread * side, 0.12 * side * swims)), breast * Vector3(ARM.x * side, ARM.y, ARM.z) + heave)
		arm.scale = Vector3(side, 1, 1)
