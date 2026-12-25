class_name B11Wind
extends FinaleAct
## The whirlwind of the second circle. The ledge winds down round the shaft, and at three
## places the wind blows up along it. It comes in gusts that can be seen on their way. Behind
## the pillar at the end of each stretch there is shelter. A gust only pushes the player
## back to the pillar before.
##
## The souls go round for ever: a crowd drawn by one shader, and two who hold each other.

const WHIRL := preload("res://game/props/finale/inferno/b11_whirl.gdshader")
const GUST := preload("res://game/props/finale/inferno/b11_gust.gdshader")
const EYE := preload("res://game/props/finale/inferno/b11_eye.gdshader")
const START := deg_to_rad(200.0) # These four are the same as in tools/finale/land/b11.py.
const TURNS := 1.35
const DROP := 7.0
const MIDDLE := 15.25
const STRETCHES: Array[Vector2] = [Vector2(100, 165), Vector2(205, 270), Vector2(310, 375)] # Degrees along the ledge.
const SHELTER := 11.0 # Degrees that a pillar shields.
const COMES := 1.4 ## Seconds in which a gust can be seen coming, blows, and is gone again.
const BLOWS := 2.6
const CALM := 5.2
const FORCE := 7.5
const SOULS := 90
const LEAVES := 700

var _time := 0.0
var _gusts: Array[MeshInstance3D] = []
var _howls: Array[AudioStreamPlayer3D] = []
var _lovers: Node3D
var _far := 0.0 # How far along the ledge the player has been, in degrees.


## A place on the ledge, by degrees along it.
static func on_ledge(degrees: float, out := MIDDLE) -> Vector3:
	var a := START + deg_to_rad(degrees)
	return Vector3(cos(a) * out, -DROP * clampf(degrees / (TURNS * 360.0), 0.0, 1.0), sin(a) * out)


## Where the player is along the ledge, in degrees.
func along() -> float:
	var at := player_at()
	var turn := rad_to_deg(fposmod(atan2(at.z, at.x) - START, TAU))
	return turn + 360.0 if turn < TURNS * 360.0 - 360.0 and at.y < on_ledge(turn).y - 2.6 else turn


## How hard the wind blows on a stretch now, from 0 to 1.
func strength(stretch: int) -> float:
	var at := fposmod(_time + stretch * 2.9, COMES + BLOWS + CALM)
	return smoothstep(COMES * 0.7, COMES, at) * (1.0 - smoothstep(COMES + BLOWS, COMES + BLOWS + 0.5, at))


func focus() -> Vector3:
	for stretch: Vector2 in STRETCHES:
		if _far < stretch.y:
			return to_global(on_ledge(stretch.y - 6.0 if along() > stretch.x - 4.0 else stretch.x - 6.0) + Vector3.UP * 1.4)
	return to_global(on_ledge(TURNS * 360.0) + Vector3.UP * 1.4)


func _build() -> void:
	_add_crowd()
	_storm(13.0, 31.0, Color("#463650"), Color("#ded4ff"), 1.0)
	_storm(22.0, -14.5, Color("#1d0f3a"), Color("#7a4fe0"), 0.7)
	_lovers = pivot(Vector3.ZERO)
	var marble := FinaleFigures.stone(Color("#cfc6d8"), 0.6, 0.0, 0.15)
	marble.set_shader_parameter(&"rim", 0.15)
	var he := FinaleFigures.one("b11_lover", marble)
	var she := FinaleFigures.one("b11_beloved", marble)
	he.position = Vector3(0.1, -0.9, 0)
	she.position = Vector3(-0.42, -1.05, 0.12)
	_lovers.add_child(he)
	_lovers.add_child(she)
	for i: int in STRETCHES.size():
		var gust := MeshInstance3D.new()
		gust.mesh = _ribbons(STRETCHES[i])
		var material := ShaderMaterial.new()
		material.shader = GUST
		material.set_shader_parameter(&"strength", 0.0)
		gust.material_override = material
		gust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(gust)
		_gusts.append(gust)
		var howl := loop("loop_moby_masthead_wind", on_ledge((STRETCHES[i].x + STRETCHES[i].y) / 2.0) + Vector3.UP, -60.0, 40.0)
		howl.pitch_scale = 0.8 + i * 0.07
		_howls.append(howl)
	var far := loop("loop_moby_chase_wind", Vector3(0, 6, 0), -8.0, 70.0)
	far.play()


func _physics_process(delta: float) -> void:
	_time += delta
	var here := along()
	if player().is_on_floor():
		_far = maxf(_far, minf(here, _far + 20.0))
	for i: int in STRETCHES.size():
		var blowing := strength(i)
		var coming := fposmod(_time + i * 2.9, COMES + BLOWS + CALM) / COMES
		(_gusts[i].material_override as ShaderMaterial).set_shader_parameter(&"strength", blowing)
		(_gusts[i].material_override as ShaderMaterial).set_shader_parameter(&"front", clampf(coming, 0.0, 1.0))
		_howls[i].volume_db = lerpf(-46.0, -2.0, blowing)
		if blowing > 0.01 and not _howls[i].playing:
			_howls[i].play()
		var stretch := STRETCHES[i]
		if blowing > 0.1 and here > stretch.x + 2.0 and here < stretch.y - SHELTER and not player().frozen:
			_push(here, stretch, blowing * delta)
	if player_at().y < -DROP - 5.0: # Over the rim, and the wind brings them back.
		player().place(to_global(on_ledge(_last_shelter()) + Vector3.UP * 0.4))
	if not is_done() and here > STRETCHES[-1].y + 4.0 and here < TURNS * 360.0 + 1.0 and _far > STRETCHES[-1].x:
		finish()


func _process(delta: float) -> void:
	# The two come past the ledge, a little faster and slower, never quite away from each other.
	var turn := _time * 0.23
	var height := 1.5 + 3.4 * sin(_time * 0.17)
	var at := Vector3(cos(turn) * 9.6, height, sin(turn) * 9.6)
	_lovers.position = _lovers.position.lerp(at, 1.0 - exp(-3.0 * delta))
	_lovers.rotation = Vector3(0.12 * sin(_time * 0.9), -turn, 0.22 + 0.1 * sin(_time * 0.6))


func _last_shelter() -> float:
	var result := 20.0
	for stretch: Vector2 in STRETCHES:
		if _far > stretch.x:
			result = stretch.x - 5.0
	return result


func _push(here: float, stretch: Vector2, amount: float) -> void:
	var a := START + deg_to_rad(here)
	var back := global_basis * Vector3(sin(a), 0, -cos(a)) # Toward the start of the ledge.
	var room := deg_to_rad(here - stretch.x) * MIDDLE
	var hit := player().move_and_collide(back * minf(FORCE * amount, room))
	if hit != null: # The ground is uneven, so along it.
		player().move_and_collide(hit.get_remainder().slide(hit.get_normal()))


func _add_crowd() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	for kind: int in 3:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = FinaleFigures.mesh(["b11_blown_a", "b11_blown_b", "b11_blown_a"][kind]) if kind < 2 else _leaf()
		many.instance_count = SOULS / 2 if kind < 2 else LEAVES
		for i: int in many.instance_count:
			var size := dice.randf_range(0.9, 1.15) if kind < 2 else dice.randf_range(0.5, 1.6)
			many.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(dice.randf_range(-0.5, 0.5), dice.randf_range(-0.4, 0.4), dice.randf_range(-0.7, 0.7))).scaled(Vector3.ONE * size), Vector3.ZERO))
			# Distance from the middle, height, how fast, and where on the way round.
			many.set_instance_custom_data(i, Color(dice.randf_range(3.0, 11.5), dice.randf_range(-9.0, 24.0), dice.randf_range(0.28, 0.62), dice.randf()))
		many.custom_aabb = AABB(Vector3(-13, -12, -13), Vector3(26, 40, 26))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		var material := ShaderMaterial.new()
		material.shader = WHIRL
		material.set_shader_parameter(&"color", Color("#8f869c") if kind < 2 else Color("#2c2436"))
		material.set_shader_parameter(&"flutter", 0.0 if kind < 2 else 1.0)
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


## A sheet of turning cloud: the sky above the shaft, and the depth below it.
func _storm(size: float, height: float, dark: Color, bright: Color, strength_: float) -> void:
	var cloud := part(_disc(size), Vector3(0, height, 0))
	var storm := ShaderMaterial.new()
	storm.shader = EYE
	storm.set_shader_parameter(&"dark", dark)
	storm.set_shader_parameter(&"bright", bright)
	storm.set_shader_parameter(&"strength", strength_)
	cloud.material_override = storm


func _disc(size: float) -> Mesh:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * size * 2.0
	plane.orientation = PlaneMesh.FACE_Y
	return plane


func _leaf() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline: Array[Vector3] = [Vector3(0, 0, -0.07), Vector3(0.035, 0.012, 0), Vector3(0, 0, 0.09), Vector3(-0.035, 0.012, 0)]
	for i: int in [0, 1, 2, 0, 2, 3]:
		tool.set_color(Color.WHITE)
		tool.set_normal(Vector3.UP)
		tool.add_vertex(outline[i])
	return tool.commit()


## Long thin bands along a stretch of the ledge, for the dust in the wind.
func _ribbons(stretch: Vector2) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 28
	var bands := 11
	for band: int in bands:
		var share := band / float(bands - 1)
		var out := MIDDLE - 1.3 + 2.4 * fposmod(share * 3.7, 1.0)
		var up := 0.15 + 2.5 * share
		for i: int in steps:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)] as Array[Vector2i]:
				var t := (i + corner.x) / float(steps)
				tool.set_uv(Vector2(t, corner.y))
				tool.set_uv2(Vector2(share, 0))
				tool.set_normal(Vector3.UP)
				tool.add_vertex(on_ledge(lerpf(stretch.x, stretch.y + 3.0, t), out + 0.25 * corner.y) + Vector3.UP * (up + 0.32 * corner.y))
	return tool.commit()
