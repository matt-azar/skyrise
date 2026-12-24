class_name AimLamp
extends Prop
## A lamp that is turned by hand: the follow spot, and the small ones on the
## catwalk rail. Its beam is drawn too. A gel frame slides into its slot.

const HINT := "[Mouse]  Swing the beam     [W] [S]  Widen, narrow     [Space]  Lamp on, off     [Esc]  Step back"
const BEAM_SHADER := "shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 tint = vec3(1.0);
uniform float strength = 0.1;
varying float along;
void vertex() { along = UV.y; }
void fragment() {
	float edge = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = tint * strength * pow(edge, 2.2) * pow(1.0 - along, 1.6);
}"
const TURN := deg_to_rad(85.0)
const DOWN := deg_to_rad(-62.0)
const UP := deg_to_rad(20.0)

@export var title := "lamp"
## The follow spot. Otherwise a small lamp on the rail.
@export var big := false
@export var home_pitch := -25.0

var yaw := 0.0
var pitch := 0.0
## Half the beam's angle, in degrees.
var beam := 9.0
var on := false
var gel := ""

var _yaw := 0.0
var _pitch := 0.0
var _speed := Vector2.ZERO
var _burn := 0.0
var _awake := 1.0
var _pan: Node3D
var _can: Node3D
var _spot: SpotLight3D
var _cone: MeshInstance3D
var _air: ShaderMaterial
var _lens: StandardMaterial3D
var _station: PropStation
var _frame: Node3D
var _slot: Interactable
var _reach := 12.0


func _ready() -> void:
	remember()
	if big:
		add_to_group(&"tv_follow_spot")
	pitch = deg_to_rad(home_pitch)
	beam = 7.0 if big else 16.0
	_pan = pivot(Vector3(0, 1.42 if big else 1.36, 0))
	_can = pivot(Vector3.ZERO, _pan)
	if big:
		TvParts.add(self, "tv_follow_yoke", _pan)
		TvParts.add(self, "tv_follow_can", _can)
	else:
		var yoke := TvParts.add(self, "tv_fix_yoke", _pan, Vector3(0, -LightRig.HANG, 0))
		yoke.rotation.z = PI
		TvParts.add(self, "tv_fix_fresnel", _can)
	_lens = StandardMaterial3D.new()
	_lens.albedo_color = Color("#1b2744")
	_lens.roughness = 0.1
	_lens.emission_enabled = true
	var glass := ArrayMesh.new()
	glass.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, LightRig._disc(0.108))
	glass.surface_set_material(0, _lens)
	part(glass, Vector3(0, 0, -0.372 if big else -0.181), _can)
	_spot = SpotLight3D.new()
	_spot.position = Vector3(0, 0, -0.45)
	_spot.spot_range = 24.0
	_spot.spot_attenuation = 0.5
	_spot.spot_angle_attenuation = 0.45
	_spot.light_specular = 0.3
	_spot.light_cull_mask = 0xFFFFF & ~TvNet.OUTDOORS
	_spot.light_bake_mode = Light3D.BAKE_DISABLED
	_can.add_child(_spot)
	_build_beam()
	_frame = pivot(Vector3(0, -0.105, -0.20 if big else -0.215), _can)
	_station = station("Aim the " + title, HINT, Vector3(0.5, 0.5, 0.36), Vector3(0, 1.4, 0.38), Vector3(0, 1.4, 0.6), Vector3(0, 1.2, -1))
	_station.view.queue_free()
	_station.view = Marker3D.new()
	_station.view.position = Vector3(0.0, 0.36, 0.72) if big else Vector3(0.0, 0.34, 0.62)
	_station.view.rotation.x = deg_to_rad(-9.0)
	_can.add_child(_station.view)
	_station.field_of_view = 65.0
	_station.pressed.connect(_on_input)
	_slot = handle("", Vector3(0.3, 0.36, 0.16), Vector3(0, 0.05, -0.20), _use_slot, _can)
	_slot.name = "GelSlot"
	_dress_gel()
	_jump()


func capture() -> Variant:
	return {"yaw": yaw, "pitch": pitch, "beam": beam, "on": on, "gel": gel}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	yaw = clampf(saved.get("yaw", 0.0), -TURN, TURN)
	pitch = clampf(saved.get("pitch", pitch), DOWN, UP)
	beam = clampf(saved.get("beam", beam), 3.0, 26.0)
	on = bool(saved.get("on", false))
	gel = String(saved.get("gel", ""))
	_dress_gel()
	_jump()


func in_use() -> bool:
	return _station.in_use()


func switch(now: bool) -> void:
	on = now
	_awake = 2.0
	sound("tv_dimmer", _pan.position, -12.0, 1.25)


## Turns by itself to a place in the world, and lights. Not while in use.
func find(place: Vector3) -> void:
	if _station.in_use():
		return
	var way := global_basis.inverse() * (place - _can.global_position)
	var goal := Vector2(clampf(atan2(-way.x, -way.z), -TURN, TURN), clampf(atan2(way.y, Vector2(way.x, way.z).length()), DOWN, UP))
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "yaw", goal.x, 3.0)
	tween.tween_property(self, "pitch", goal.y, 3.0)
	tween.tween_property(self, "beam", 5.0, 3.0)
	if not on:
		switch(true)
	_awake = 6.0


func _use_slot(player: Player) -> void:
	var hands := Hands.of(player)
	var old := gel
	var held := hands.item
	if held != null and String(held.id).begins_with("gel:"):
		gel = held.data.gel
		hands.discard()
		if not old.is_empty():
			hands.take(GelFrame.make(self, old))
	elif not old.is_empty():
		gel = ""
		hands.take(GelFrame.make(self, old))
	else:
		Captions.say(self, "It takes a gel frame. There is a rack of them on the north side.")
		return
	sound("tv_frame", _pan.position, -12.0)
	_dress_gel()
	_awake = 1.0


func _dress_gel() -> void:
	for child: Node in _frame.get_children():
		child.queue_free()
	if not gel.is_empty():
		GelFrame.dress(self, gel, _frame)
	_slot.prompt = "Gel slot" if gel.is_empty() else "Take out the %s gel" % gel


func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := (event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity
		steer(-motion.x, -motion.y)
	elif event.is_action_pressed(&"fire") and _station.is_held():
		switch(not on)


func steer(across: float, up: float) -> void:
	yaw = clampf(yaw + across * 0.7, -TURN, TURN)
	pitch = clampf(pitch + up * 0.7, DOWN, UP)
	_awake = 2.0


func _process(delta: float) -> void:
	if _station.in_use():
		_awake = 2.0
		beam = clampf(beam + _station.stick().y * 9.0 * delta, 3.0, 26.0)
		var push := Input.get_vector(&"look_right", &"look_left", &"look_down", &"look_up")
		if push != Vector2.ZERO:
			steer(push.x * 1.6 * delta, push.y * 1.6 * delta)
	elif _awake <= 0.0:
		return
	_awake -= delta
	delta = minf(delta, 0.1)
	var across := TvParts.glide(_yaw, _speed.x, yaw, 48.0, delta)
	var up := TvParts.glide(_pitch, _speed.y, pitch, 48.0, delta)
	_yaw = across.x
	_pitch = up.x
	_speed = Vector2(across.y, up.y)
	_burn = lerpf(_burn, 1.0 if on else 0.0, 1.0 - exp(-7.0 * delta))
	if _awake <= 0.0:
		_burn = 1.0 if on else 0.0
	_pose()


func _jump() -> void:
	_yaw = yaw
	_pitch = pitch
	_speed = Vector2.ZERO
	_burn = 1.0 if on else 0.0
	_pose()


func _pose() -> void:
	_pan.rotation.y = _yaw
	_can.rotation.x = _pitch
	var color := Color("#fff0dc") * (GelFrame.tint(gel) if not gel.is_empty() else Color.WHITE)
	_spot.visible = _burn > 0.01
	_spot.light_color = color
	_spot.spot_angle = beam
	_spot.light_energy = _burn * (30.0 if big else 14.0) * clampf(9.0 / beam, 0.5, 1.8)
	_lens.emission = color
	_lens.emission_energy_multiplier = _burn * 5.0
	_cone.visible = _spot.visible
	if _cone.visible:
		if is_inside_tree() and get_world_3d() != null:
			var from := _spot.global_position
			var query := PhysicsRayQueryParameters3D.create(from, from - _spot.global_basis.z * 24.0, 1, [get_rid()])
			var hit := get_world_3d().direct_space_state.intersect_ray(query)
			_reach = from.distance_to(hit.position) if not hit.is_empty() else 24.0
		var wide := tan(deg_to_rad(beam)) * _reach / 0.108
		_cone.scale = Vector3(wide, wide, _reach)
		_air.set_shader_parameter(&"tint", Vector3(color.r, color.g, color.b))
		_air.set_shader_parameter(&"strength", _burn * (0.16 if big else 0.07))


## An open cone, from a narrow end at the lens to a wide one a metre on.
func _build_beam() -> void:
	const SIDES := 32
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var spots := PackedVector2Array()
	var indices := PackedInt32Array()
	for i: int in SIDES + 1:
		var way := Vector2.from_angle(TAU * i / SIDES)
		for end: int in 2:
			points.append(Vector3(way.x * 0.108 * (1.0 if end == 1 else 0.12), way.y * 0.108 * (1.0 if end == 1 else 0.12), -end))
			normals.append(Vector3(way.x, way.y, 0.05).normalized())
			spots.append(Vector2(float(i) / SIDES, end))
		if i > 0:
			var a := (i - 1) * 2
			indices.append_array([a, a + 1, a + 2, a + 2, a + 1, a + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = spots
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_air = ShaderMaterial.new()
	_air.shader = Shader.new()
	_air.shader.code = BEAM_SHADER
	mesh.surface_set_material(0, _air)
	_cone = part(mesh, Vector3.ZERO, _spot)
	_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cone.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
