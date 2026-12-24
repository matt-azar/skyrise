class_name LibStacksCeiling
extends Prop
## The glass floor of the upper stacks as the lower ones see it. When somebody
## stands still below for a while, somebody walks over it. They stop when the
## player moves, and there is never anybody upstairs.

const STILL := 22.0 ## Seconds of standing still before they come.
const STRIDE := 0.62
const PACE := 0.68 ## Seconds for one step.
const LINE := -13.88 ## The main aisle upstairs, where they walk.
const WALK := Vector2(-11.8, -0.4) ## How far it runs, in z.
const UP := 4.085

var steps := 0 ## How many they have taken, for tests.
var walking := false

var _look: ShaderMaterial
var _watch: Timer
var _was := Vector3.INF
var _still := 0.0
var _rest := 0.0 ## Seconds until they may come again.
var _at := 0.0
var _way := 1.0
var _until := 0.0
var _left := false
var _halted := 0.0


func _ready() -> void:
	_look = ShaderMaterial.new()
	_look.shader = load("res://game/props/lib/stacks_lens.gdshader") as Shader
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_look)
	# All of the room but the stair.
	for rect: Rect2 in [Rect2(-19.86, -14.86, 10.56, 16.07), Rect2(-9.3, -14.86, 1.21, 8.64), Rect2(-9.3, 0.2, 1.21, 1.01)]:
		var corners: Array[Vector2] = [rect.position, Vector2(rect.position.x, rect.end.y), rect.end, Vector2(rect.end.x, rect.position.y)]
		for i: int in [0, 1, 2, 0, 2, 3]:
			tool.set_normal(Vector3.DOWN)
			tool.add_vertex(Vector3(corners[i].x - position.x, UP, corners[i].y - position.z))
	var pane := part(tool.commit(), Vector3.ZERO)
	pane.name = "Lenses"
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_watch = Timer.new()
	_watch.wait_time = 1.0
	_watch.autostart = true
	_watch.timeout.connect(_look_down)
	add_child(_watch)
	set_process(false)


## Whether somebody is in the lower stacks, where they would hear it.
func _is_below(player: Player) -> bool:
	var at := player.global_position
	return absf(at.y - global_position.y) < 1.0 and at.x > -19.9 and at.x < -8.0 and at.z > -15.0 and at.z < 1.3


func _look_down() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or walking:
		return
	_rest = maxf(_rest - 1.0, 0.0)
	var at := player.global_position
	_still = _still + 1.0 if at.distance_to(_was) < 0.15 and _is_below(player) else 0.0
	_was = at
	if _still >= STILL and _rest <= 0.0:
		come(player)


## Somebody starts to walk, from the far end toward the player.
func come(player: Player) -> void:
	var z := clampf(player.global_position.z, WALK.x, WALK.y)
	_way = 1.0 if z > (WALK.x + WALK.y) / 2.0 else -1.0
	_at = maxf(z - 6.0, WALK.x) if _way > 0.0 else minf(z + 6.0, WALK.y)
	_until = 0.0
	_halted = 0.0
	_was = player.global_position
	walking = true
	set_process(true)


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	if _halted > 0.0: # Listening. Then they are not there.
		_halted -= delta
		if _halted < 1.0:
			_fade(maxf(_halted, 0.0))
		if _halted <= 0.0:
			_stop()
		return
	if player.global_position.distance_to(_was) > 0.35:
		_halted = 4.0
		return
	_until -= delta
	if _until > 0.0:
		return
	_until = PACE
	_at += _way * STRIDE
	_left = not _left
	steps += 1
	if _at < WALK.x or _at > WALK.y:
		_stop()
		return
	var turned := 0.0 if _way > 0.0 else PI
	var foot := Vector4(LINE + (0.1 if _left else -0.1) * _way, _at, turned, 1.0)
	_look.set_shader_parameter(&"left_foot" if _left else &"right_foot", foot)
	_look.set_shader_parameter(&"body", Vector4(LINE, _at - _way * STRIDE * 0.4, 0, 1.0))
	Sounds.play(self, "lib_stacks_step_%d" % (steps % 4), to_local(Vector3(foot.x, global_position.y + UP + 0.3, foot.y)), -5.0, randf_range(0.96, 1.04))
	# The other foot comes up once this one is down.
	var other := &"right_foot" if _left else &"left_foot"
	get_tree().create_timer(PACE * 0.55, false).timeout.connect(func() -> void:
		if walking and _halted <= 0.0:
			_look.set_shader_parameter(other, Vector4.ZERO))


func _fade(amount: float) -> void:
	for foot: StringName in [&"left_foot", &"right_foot", &"body"]:
		var old: Variant = _look.get_shader_parameter(foot)
		if old is Vector4 and (old as Vector4).w > 0.0:
			_look.set_shader_parameter(foot, Vector4((old as Vector4).x, (old as Vector4).y, (old as Vector4).z, maxf(amount, 0.001)))


func _stop() -> void:
	for foot: StringName in [&"left_foot", &"right_foot", &"body"]:
		_look.set_shader_parameter(foot, Vector4.ZERO)
	walking = false
	_still = 0.0
	_rest = randf_range(70.0, 160.0)
	set_process(false)
