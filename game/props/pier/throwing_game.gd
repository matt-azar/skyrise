class_name PierThrowingGame
extends Prop
## Base for the Midway's games of skill: aiming by mouse or stick, a gloved hand, the mark
## that shows how the arm feels, the best score on a slate, and the tickets.
##
## A game overrides `_start`, `_stop`, `_press`, `_let_go`, `_tick` and `_is_busy`. Its origin is
## under the middle of the counter's front, with the player at +Z.

const FALL := 9.8
const RING := preload("res://game/props/pier/throwing_ring.gdshader")
const CHALK := Color(0.85, 0.83, 0.78)
const GLOVE := "#54412f"
const CUFF := "#2a323b"
const SWEET := 0.7 # Seconds of drawing back until the arm is just right.
const SWEET_LONG := 0.22
const STRAIN := 1.35 # And until it is as wrong as it gets.

var post: PropStation
var best := 0

var _id := ""
var _aim := Vector2.ZERO # Radians, left and up.
var _aim_most := Vector2(0.4, 0.28)
var _eye := Vector3.ZERO
var _look := Vector3.ZERO
var _lean := 0.0
var _lean_most := 0.35
var _time := 0.0
var _mark: MeshInstance3D
var _slate: Label3D
var _hint := ""


## Makes the station. `space` is what to point at, and the eye looks from `eye` to `focus`.
func set_up(id: String, prompt: String, hint: String, space: Vector3, at: Vector3, eye: Vector3, focus: Vector3, field: float) -> void:
	_id = id
	_hint = hint
	_eye = eye
	remember()
	post = station(prompt, hint, space, at, eye, focus)
	post.field_of_view = field
	post.process_priority = -1
	_look = post.view.rotation
	post.began.connect(func() -> void:
		_aim = Vector2.ZERO
		_lean = 0.0
		_say_best()
		set_process(true)
		_start())
	post.finished.connect(func() -> void:
		_mark.hide()
		_stop())
	post.pressed.connect(_on_pressed)
	_mark = MeshInstance3D.new()
	var square := QuadMesh.new()
	square.size = Vector2.ONE * 0.3
	_mark.mesh = square
	var ink := ShaderMaterial.new()
	ink.shader = RING
	ink.render_priority = 10
	_mark.material_override = ink
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark.position = Vector3(0, 0, -1.5)
	_mark.hide()
	post.view.add_child(_mark)
	set_process(false)


## Writes the best score on a slate the signs prop hangs up.
func slate(at: Vector3, turn: Vector3) -> void:
	_slate = words("-", 0.075, at, CHALK, "hand")
	_slate.rotation_degrees = turn
	_slate.visibility_range_end = 9.0


func capture() -> Variant:
	return {"best": best}


func restore(state: Variant) -> void:
	best = int((state as Dictionary).get("best", 0))
	_show_best()


## Ends a round: remembers the best and pays.
func finish(score: int, tickets: int) -> void:
	if score > best:
		best = score
		_show_best()
	Pier.pay(self, _id, tickets)


func _show_best() -> void:
	if _slate != null:
		_slate.text = str(best) if best > 0 else "-"


func _say_best() -> void:
	post.say_hint(_hint + ("      Best  %d" % best if best > 0 else ""))


## Shows the points of the round so far.
func _say_points(points: int) -> void:
	if post.in_use():
		post.say_hint("Points  %d      Best  %d      %s" % [points, best, _hint])


func _start() -> void:
	pass


## The player left, perhaps halfway.
func _stop() -> void:
	pass


func _press() -> void:
	pass


func _let_go() -> void:
	pass


func _tick(_delta: float) -> void:
	pass


## True while something still moves with nobody playing.
func _is_busy() -> bool:
	return false


func _on_pressed(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		_turn(-motion.screen_relative * Player.MOUSE_RADIANS * 0.55 * Settings.mouse_sensitivity)
		return
	var click := event as InputEventMouseButton
	if (click != null and click.button_index == MOUSE_BUTTON_LEFT) or (click == null and event.is_action(&"fire")):
		if event.is_echo():
			return
		if event.is_pressed():
			_press()
		else:
			_let_go()


func _turn(by: Vector2) -> void:
	_aim = (_aim + by).clamp(-_aim_most, _aim_most)


func _process(delta: float) -> void:
	_time += delta
	if post.in_use():
		var pad := Input.get_vector(&"look_right", &"look_left", &"look_down", &"look_up")
		_turn(pad * pad.length() * 0.9 * delta)
		_lean = move_toward(_lean, post.stick().x * _lean_most, delta * 0.9) if post.stick().x != 0.0 else _lean
		_place_view()
	_tick(delta)
	if not post.in_use() and not _is_busy():
		set_process(false)


func _place_view() -> void:
	var sway := _sway()
	post.view.position = _eye + Vector3(_lean, 0, 0) - post.position
	post.view.rotation = Vector3(_look.x + _aim.y + sway.y, _look.y + _aim.x + sway.x, 0)


## How far the hands wander off, in radians.
func _sway() -> Vector2:
	return Vector2.ZERO


func _wander(size: float, pace := 1.0) -> Vector2:
	return Vector2(sin(_time * 1.3 * pace) + 0.5 * sin(_time * 2.9 * pace + 1.0), sin(_time * 1.7 * pace + 2.0) + 0.5 * sin(_time * 3.7 * pace)) * size


## Where the middle of the view meets a plane, from the prop's origin.
func aimed_at(plane: Plane) -> Vector3:
	var eye := to_local(post.view.global_position)
	var way := (to_local(post.view.to_global(Vector3.FORWARD)) - eye).normalized()
	var hit: Variant = plane.intersects_ray(eye, way)
	return hit if hit != null else eye + way * 3.0


## How strong a throw is after drawing back this long: 1 is just right.
static func strength(drawn: float) -> float:
	if drawn < SWEET:
		return smoothstep(0.0, SWEET, drawn)
	return 1.0 + 0.2 * smoothstep(SWEET + SWEET_LONG, STRAIN, drawn)


## The speed that carries something to a place in this many seconds.
static func toss(from: Vector3, to: Vector3, seconds: float) -> Vector3:
	return (to - from) / seconds + Vector3.UP * FALL * seconds / 2.0


## The circle closes as the arm comes right and opens again when it strains.
func _show_mark(power: float, strong := 0.55) -> void:
	var off := absf(1.0 - power)
	var ink := _mark.material_override as ShaderMaterial
	ink.set_shader_parameter(&"radius", 0.09 + (0.6 * off if power < 1.0 else 1.6 * off))
	ink.set_shader_parameter(&"strength", strong)


## A leather glove, palm up and fingers curled, with its wrist toward +Z.
static func glove() -> ArrayMesh:
	var made := PierThrowingMesh.new()
	made.ball(Vector3(0.09, 0.045, 0.1), GLOVE, Vector3(0, -0.045, 0.02), 14)
	for i: int in 4:
		var x := -0.033 + i * 0.022
		var long := [0.9, 1.0, 1.0, 0.82][i] as float
		var path := PackedVector3Array([Vector3(x, -0.045, -0.015), Vector3(x * 1.05, -0.04, -0.045 * long), Vector3(x * 1.05, -0.015, -0.062 * long), Vector3(x, 0.012, -0.055 * long), Vector3(x * 0.9, 0.024, -0.042 * long)])
		made.add(Shapes.tube(path, 0.0105, null, 9), GLOVE)
		made.ball(Vector3.ONE * 0.021, GLOVE, path[4], 8)
	var thumb := PackedVector3Array([Vector3(-0.036, -0.05, 0.035), Vector3(-0.056, -0.03, 0.012), Vector3(-0.055, -0.002, -0.006), Vector3(-0.043, 0.018, -0.014)])
	made.add(Shapes.tube(thumb, 0.0125, null, 9), GLOVE)
	made.ball(Vector3.ONE * 0.025, GLOVE, thumb[3], 8)
	made.add(Shapes.tube(PackedVector3Array([Vector3(0, -0.047, 0.05), Vector3(0.004, -0.055, 0.1)]), 0.03, null, 12), GLOVE)
	made.add(Shapes.tube(PackedVector3Array([Vector3(0.003, -0.053, 0.085), Vector3(0.01, -0.07, 0.18), Vector3(0.03, -0.12, 0.42)]), 0.041, null, 14), CUFF)
	made.add(Shapes.tube(PackedVector3Array([Vector3(0.0025, -0.0525, 0.08), Vector3(0.0045, -0.056, 0.105)]), 0.045, null, 14), CUFF)
	return made.done(0.8)


## Bits that fly off something and fall out of sight.
class Bits extends MultiMeshInstance3D:
	const COUNT := 14

	var _at: Array[Vector3] = []
	var _speed: Array[Vector3] = []
	var _color := Color.WHITE
	var _left := 0.0

	func _init() -> void:
		var shard := PrismMesh.new()
		shard.size = Vector3(0.018, 0.014, 0.003)
		shard.material = PierThrowingMesh.paint(0.85)
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_colors = true
		multimesh.mesh = shard
		multimesh.instance_count = COUNT
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		custom_aabb = AABB(Vector3(-3, 0, -4), Vector3(6, 3, 4))
		hide()

	func burst(at: Vector3, color: Color, force := 1.0) -> void:
		_at.clear()
		_speed.clear()
		for i: int in COUNT:
			_at.append(at + Vector3(randf_range(-0.02, 0.02), randf_range(-0.02, 0.02), 0.01))
			_speed.append(Vector3(randf_range(-1, 1), randf_range(-0.3, 1.4), randf_range(0.1, 1.1)) * force)
			multimesh.set_instance_color(i, color.darkened(randf_range(0.0, 0.3)))
		_left = 0.9
		show()
		tick(0.0)

	func tick(delta: float) -> void:
		if _left <= 0.0:
			return
		_left -= delta
		visible = _left > 0.0
		for i: int in COUNT:
			_speed[i] += Vector3.DOWN * FALL * delta
			_at[i] += _speed[i] * delta
			multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(i + _left * 9.0, i * 2.0 + _left * 7.0, i)), _at[i]))
