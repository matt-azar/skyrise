class_name B18Climb
extends FinaleAct
## "From fell to fell descended downward then, between the thick hair and the frozen crust." The player
## climbs down Lucifer's side. At the hip the view rolls over: what was down is up, and they climb on, now
## upward, and come out at his feet.
##
## The shaft stands in the lake as it was carved, and in the cave upside down. Halfway the view passes from
## one to the other. Both look alike, so nobody sees it. It has its own space: the hide is at +Z, the
## mouth at the lake at 0, and the one in the cave at -DEEP.

const DEEP := 18.0 # Also in tools/finale/b18_places.py.
const HIP := -9.0
const ROLL := 2.7 # Meters before and after the hip in which the view turns.
const FAST := 0.75
const SLOW := 0.42 # While it turns.
const HOLD := 0.42 # From one lock of hair to the next.
const TURN_AWAY := 2.3 # Meters before the end in which the player turns from the hide.
const EYES := 1.67
const PIT := 0.55 # So far below the ground they have fallen into the gap.
const APART := -70.0 # The cave is south of this, and the lake north.
const HINT := "[W]  Climb      [S]  Go back"
const VEIL := preload("res://game/props/finale/inferno/b18_veil.gdshader")

## Where the player is on the way, in meters from the lake.
var along := 0.0
var from_lake := true
var in_cave := false

var _path := Curve3D.new()
var _shafts: Array[Node3D] = []
var _materials: Array[ShaderMaterial] = []
var _holds: Array[B18Hold] = []
var _hold: B18Hold
var _look := Vector2.ZERO
var _speed := 0.0
var _veil := ColorRect.new()
var _heard := 0 # The last hold that was heard.
var _breathing: AudioStreamPlayer3D
var _set := false


func focus() -> Vector3:
	return to_global(B18Lake.place(B18Lake.data().mouth) + Vector3.UP * 1.0) if not in_cave else _shafts[1].to_global(Vector3(0, -DEEP - 1.0, 0))


func _build() -> void:
	var mouth: Array = B18Lake.data().mouth
	var out_at: Array = B18Lake.data().out_at
	for i: int in 2:
		var shaft := pivot(B18Lake.place(mouth) if i == 0 else B18Lake.place(out_at) + Vector3(0, -DEEP, 0))
		var turn := deg_to_rad(mouth[3]) if i == 0 else PI
		# Its -Z is the way out from his body.
		shaft.basis = Basis(Vector3.UP, turn + PI) * Basis(Vector3.BACK, 0.0 if i == 0 else PI)
		var material := B18Lake.freeze(B18Lake.paint("shaft"))
		material.set_shader_parameter(&"deep", DEEP)
		B18Lake.body("shaft", material, shaft, false)
		var lip := MeshInstance3D.new()
		lip.mesh = _lip()
		var snow := B18Lake.snow()
		if i == 1: # The cave is darker, and its light warm.
			snow.set_shader_parameter(&"seen", Vector2(0.12, 0.7))
			snow.set_shader_parameter(&"tint", Color("#8f989c"))
			snow.set_shader_parameter(&"thin", Color("#7c8488"))
			snow.set_shader_parameter(&"snowy", 0.0)
		lip.material_override = snow
		lip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lip)
		lip.transform = Transform3D(Basis(Vector3.UP, turn + PI), B18Lake.place(mouth if i == 0 else out_at))
		_shafts.append(shaft)
		_materials.append(material)
		var hold := B18Hold.new()
		hold.name = "HoldAtLake" if i == 0 else "HoldInCave"
		hold.prompt = "Climb down"
		hold.hint = HINT
		add_child(hold)
		hold.global_transform = Transform3D(shaft.global_basis, shaft.to_global(Vector3(0, 0.7 if i == 0 else -DEEP - 0.7, 0.35)))
		Blocks.add_shape(hold, "Shape", Vector3(2.4, 2.6, 0.5), Vector3.ZERO)
		hold.view = Marker3D.new()
		add_child(hold.view)
		hold.began.connect(_begin.bind(i == 0))
		hold.finished.connect(_end)
		hold.looked.connect(func(by: Vector2) -> void: _look = (_look + by).clamp(Vector2(-1.1, -0.9), Vector2(1.1, 0.9)))
		_holds.append(hold)
	if is_done(): # From here on there is light at the end of it from either side.
		for material: ShaderMaterial in _materials:
			material.set_shader_parameter(&"open_", Vector2(1.0, 1.3))
	for point: Vector3 in [Vector3(0, EYES, -2.15), Vector3(0, 1.35, -1.05), Vector3(0, 0.1, -0.36), Vector3(0, -1.6, -0.30), Vector3(0, -DEEP + 1.6, -0.30), Vector3(0, -DEEP - 0.1, -0.36), Vector3(0, -DEEP - 1.35, -1.05), Vector3(0, -DEEP - EYES, -2.15)]:
		_path.add_point(point)
	for i: int in range(1, _path.point_count - 1):
		var pull := (_path.get_point_position(i + 1) - _path.get_point_position(i - 1)).normalized() * 0.4
		_path.set_point_in(i, -pull)
		_path.set_point_out(i, pull)
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dark := ShaderMaterial.new()
	dark.shader = VEIL
	_veil.material = dark
	_veil.visible = false
	layer.add_child(_veil)
	_breathing = loop("loop_b18_shaft", Vector3(0, -8, 0), -60.0, 60.0, _shafts[0])
	set_process(false)


## Ice that has crept over the edge of the gap. It hides where the shaft meets the lake, and the rock of the cave.
## The hide is at +Z.
static func _lip() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around := 72
	var outline: Array[Vector3] = [Vector3(0.80, -0.75, 1.0), Vector3(0.88, -0.24, 1.0), Vector3(0.94, 0.0, 1.0), Vector3(1.05, 0.075, 1.0), Vector3(1.18, 0.085, 1.0), Vector3(1.33, 0.05, 0.75), Vector3(1.5, 0.02, 0.35), Vector3(1.8, 0.008, 0.0)] # How far out, how high, and how much lies there.
	for ring: Vector3 in outline:
		for i: int in around:
			var a := TAU * i / around
			var out := ring.x * (1.0 + 0.035 * sin(a * 5.0 + 1.0) + 0.025 * sin(a * 11.0 + 2.0) + (ring.x - 0.8) * 0.16 * sin(a * 3.0))
			tool.set_color(Color(0.95, 0.9, 0.9, ring.z))
			tool.add_vertex(Vector3(sin(a) * out * 1.72, ring.y * (1.0 + 0.4 * sin(a * 7.0 + ring.x * 9.0)), cos(a) * out * 1.5 - 0.42))
	for j: int in outline.size() - 1:
		for i: int in around:
			var a := j * around + i
			var b := j * around + (i + 1) % around
			for index: int in [a, b, a + around, b, b + around, a + around]:
				tool.add_index(index)
	tool.generate_normals()
	return tool.commit()


func length() -> float:
	return _path.get_baked_length()


## How far the view has rolled at a place in the shaft, from 0 to 1.
static func rolled(height: float) -> float:
	var t := clampf((HIP + ROLL - height) / (2.0 * ROLL), 0.0, 1.0)
	return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)


## The eyes at a place on the way, in the shaft's own space.
func eyes_at(at: float) -> Transform3D:
	var spot := _path.sample_baked(at)
	var roll := rolled(spot.y)
	var way := 1.0 if from_lake else -1.0
	var most := length()
	var ending := most - at if from_lake else at
	var begun := at if from_lake else most - at
	# Down along the way at first, and up along it once it has turned.
	var pitch := way * lerpf(-0.42, 0.42, roll) * smoothstep(0.0, 2.6, ending) - 0.45 * exp(-pow((begun - 1.0) / 0.9, 2.0))
	var away := smoothstep(TURN_AWAY, 0.1, ending)
	pitch += away * (0.42 if from_lake else 0.10)
	var sway := sin(at / HOLD * PI)
	spot.x += sway * 0.035
	var turn := Basis(Vector3.BACK, roll * PI) * Basis(Vector3.UP, PI + away * PI + _look.x * (1.0 - away)) * Basis(Vector3.RIGHT, pitch + _look.y * (1.0 - away))
	return Transform3D(turn * Basis(Vector3.BACK, sway * 0.012), spot)


## Whether the player is on the cave's side of the hip.
func is_past() -> bool:
	return _path.sample_baked(along).y < HIP


func _begin(at_lake: bool) -> void:
	_hold = _holds[0 if at_lake else 1]
	from_lake = at_lake
	along = 0.0 if at_lake else length()
	_speed = 0.0
	_look = Vector2.ZERO
	_heard = floori(along / HOLD)
	_veil.visible = true
	_place()
	sound("b18_grip", _hold.position, -6.0)
	_breathing.play()
	set_process(true)


func _end() -> void:
	set_process(false)
	_veil.visible = false
	_breathing.stop()
	if _hold != null: # Or called away.
		_stand(is_past())
	_hold = null


func _process(delta: float) -> void:
	if _hold == null or _hold.player == null:
		return
	var way := 1.0 if from_lake else -1.0
	var input := -_hold.stick().y
	var spot := _path.sample_baked(along)
	var turning := smoothstep(ROLL + 0.8, ROLL - 0.4, absf(spot.y - HIP))
	_speed = lerpf(_speed, input * lerpf(FAST, SLOW, turning), 1.0 - exp(-5.0 * delta))
	var pull := 0.45 + 0.75 * absf(sin(along / HOLD * PI)) # Hand over hand.
	along = clampf(along + _speed * lerpf(pull, 0.85, turning) * way * delta, 0.0, length())
	_look = _look.lerp(Vector2.ZERO, 1.0 - exp(-0.35 * delta * absf(_speed)))
	var hold := floori(along / HOLD)
	if hold != _heard:
		_heard = hold
		sound("b18_grip" if hold % 3 != 0 else "b18_grip_ice", _shaft().position + _shaft().basis * spot, randf_range(-13.0, -9.0), randf_range(0.88, 1.1))
	_place()
	var began := 0.0 if from_lake else length()
	var ended := length() - began
	if absf(along - ended) < 0.02:
		_arrive()
	elif absf(along - began) < 0.02 and input < 0.0:
		_hold.is_between = false
		_hold.leave()


func _shaft() -> Node3D:
	return _shafts[1 if is_past() else 0]


func _place() -> void:
	_hold.is_between = along > 0.6 and along < length() - 0.05
	var past := is_past()
	if past != in_cave:
		show_side(past)
	var eyes := eyes_at(along)
	_hold.aim(_shaft().global_transform * eyes)
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(&"eye", eyes.origin)
	var roll := rolled(eyes.origin.y)
	var veil := _veil.material as ShaderMaterial
	veil.set_shader_parameter(&"strength", 0.92 * smoothstep(0.0, 0.12, roll) * smoothstep(1.0, 0.88, roll))
	var size := get_viewport().get_visible_rect().size
	veil.set_shader_parameter(&"ratio", size.x / maxf(size.y, 1.0))
	# The lake's light fades, and the other comes.
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(&"open_", Vector2(lerpf(1.0, 0.25, roll), lerpf(0.15, 1.3, roll)))
	_breathing.volume_db = -9.0 - 6.0 * absf(roll - 0.5)


func _arrive() -> void:
	_hold.is_between = false
	var cave := from_lake
	_hold.leave()
	if cave and not is_done():
		finish()
		B18Cave.of(self).wake()
		B18Lake.of(self).fall_still(1.0)


## Puts the body down beside a mouth, looking away from him.
func _stand(cave: bool) -> void:
	var shaft := _shafts[1 if cave else 0]
	var at := shaft.to_global(Vector3(0, -DEEP if cave else 0.0, -2.15))
	var ahead := -shaft.global_basis.z
	at.y = global_position.y + 0.06
	player().place(at, atan2(-ahead.x, -ahead.z), 0.42 if cave else 0.10)


## Only one half of the level is lit and drawn at a time.
func show_side(cave: bool) -> void:
	in_cave = cave
	_set = true
	var ground := FinaleGround.of(self)
	var look: Dictionary = ground.look.cave if cave else ground.look
	for which: String in ["key_a", "key_b"]:
		var key: Dictionary = look[which]
		ground.move(which, B18Lake.place(key.at), key.reach)
		ground.shine(which, Color(String(key.color)), key.energy)
	for which: String in ["above", "below"]:
		ground.shine(which, Color(String(look[which][0])), look[which][1])
	var air := ground.air
	air.background_color = Color(String(look.air))
	air.ambient_light_color = Color(String(look.above[0]))
	air.ambient_light_energy = look.above[1]
	air.fog_light_color = Color(String(look.fog.color))
	air.fog_light_energy = look.fog.energy
	air.fog_density = look.fog.density
	for node: Node in ground.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		piece.visible = (piece.material_override == ground.material_of("b18_cave")) == cave
	B18Lake.of(self).visible = not cave
	B18Cave.of(self).show_light(cave)
	_shafts[0].visible = not cave
	_shafts[1].visible = cave


func _physics_process(_delta: float) -> void:
	var who := player()
	if who == null or _hold != null:
		return
	var at := player_at()
	var camera := get_viewport().get_camera_3d()
	var eyes := to_local(camera.global_position).z if camera != null else at.z
	if camera != null:
		_materials[1 if eyes > APART else 0].set_shader_parameter(&"eye", _shafts[1 if eyes > APART else 0].to_local(camera.global_position))
	if not _set or (eyes > APART) != in_cave:
		show_side(eyes > APART)
	if at.y > -PIT or who.frozen or who.station != null:
		return
	# Into the gap, or out of the land.
	var shaft := _shafts[1 if at.z > APART else 0]
	var near := shaft.to_local(who.global_position)
	if Vector2(near.x, near.z + 0.4).length() < 2.6 and at.y > -4.0:
		_holds[1 if at.z > APART else 0].use(who)
	elif at.y < -3.5:
		if at.z > APART:
			who.place(to_global(Vector3(0.4, 0.1, 6.0)), 0.0, 0.0)
		else:
			var gate := B18Lake.place(B18Lake.data().gate)
			who.place(to_global(gate + Vector3(0, 0.1, -2.6)), 0.0, 0.0)


func _show_done() -> void:
	pass
