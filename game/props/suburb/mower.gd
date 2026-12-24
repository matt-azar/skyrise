class_name SuburbMower
extends Prop
## A lawn mower. The third pull of the cord starts it. Push it over the turf and
## it leaves stripes, which stay.

const CELLS := Vector2i(200, 150)
const CORNER := Vector2(-20, -15)
const CELL := 0.2
const AHEAD := 0.92

var running := false
var pulls := 0
var pushed_by: Player

var _engine: AudioStreamPlayer3D
var _body: Node3D
var _cord: Interactable
var _grip: Interactable
var _cut: Image
var _shown: ImageTexture
var _left := 0.0
var _fresh := false
var _dirty := false


func _ready() -> void:
	remember()
	_body = pivot(Vector3.ZERO)
	const RED := "#b3322c r0.3 m0.1"
	rounded(Vector3(0.5, 0.13, 0.62), 0.05, Vector3(0, 0.17, 0), RED, _body)
	cylinder(0.12, 0.13, Vector3(0, 0.29, 0.02), "#2a2c30 r0.5", _body)
	cylinder(0.09, 0.03, Vector3(0, 0.37, 0.02), "#d8d4c8 r0.4", _body)
	rounded(Vector3(0.14, 0.07, 0.1), 0.02, Vector3(0.15, 0.27, 0.1), "#d8d4c8 r0.4", _body)
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.24, 0.24]:
			var wheel := cylinder(0.1, 0.05, Vector3(side * 0.27, 0.1, z), "#22242a r0.8", _body)
			wheel.rotation.z = PI / 2.0
			cylinder(0.045, 0.055, Vector3(side * 0.27, 0.1, z), "#d8d4c8 r0.4", _body).rotation.z = PI / 2.0
	tube([Vector3(-0.2, 0.2, 0.26), Vector3(-0.2, 0.92, 0.72), Vector3(-0.14, 0.98, 0.76), Vector3(0.14, 0.98, 0.76), Vector3(0.2, 0.92, 0.72), Vector3(0.2, 0.2, 0.26)], 0.012, "#c8ccce r0.3 m0.8", _body)
	tube([Vector3(-0.14, 0.98, 0.76), Vector3(0.14, 0.98, 0.76)], 0.017, "#22242a r0.8", _body)
	box(Vector3(0.05, 0.018, 0.018), Vector3(-0.13, 0.4, 0.05), "#22242a r0.6", _body)
	_cord = handle("Pull the cord", Vector3(0.42, 0.26, 0.4), Vector3(0, 0.38, 0), func(_player: Player) -> void: pull(), _body)
	_cord.name = "Cord"
	_grip = handle("Push the mower", Vector3(0.5, 0.3, 0.26), Vector3(0, 0.94, 0.72), func(player: Player) -> void: take_hold(player), _body)
	_grip.name = "Grip"
	_engine = loop("loop_suburb_mower", Vector3(0, 0.3, 0), -6.0, 34.0)
	_cut = Image.create_empty(CELLS.x, CELLS.y, false, Image.FORMAT_RG8)
	_shown = ImageTexture.create_from_image(_cut)
	(Blocks.material("suburb_ground") as ShaderMaterial).set_shader_parameter(&"mown", _shown)
	set_process(false)


func capture() -> Variant:
	return [position.x, position.z, rotation.y, Marshalls.raw_to_base64(_cut.save_png_to_buffer())]


func restore(state: Variant) -> void:
	position = Vector3(float(state[0]), position.y, float(state[1]))
	rotation.y = float(state[2])
	var kept := Image.new()
	if kept.load_png_from_buffer(Marshalls.base64_to_raw(String(state[3]))) == OK and kept.get_size() == CELLS:
		kept.convert(Image.FORMAT_RG8)
		_cut = kept
		_shown.update(_cut)


func pull() -> void:
	if running:
		_stop()
		return
	pulls += 1
	sound("suburb_pull", Vector3(0, 0.4, 0), -6.0)
	if pulls % 3 != 0:
		get_tree().create_timer(0.45, false).timeout.connect(func() -> void: sound("suburb_sputter", Vector3(0, 0.3, 0), -8.0))
		return
	running = true
	_left = 150.0
	_cord.prompt = "Turn off the mower"
	_engine.pitch_scale = 0.6
	_engine.play()
	create_tween().tween_property(_engine, ^"pitch_scale", 1.0, 0.9)
	set_process(true)


func mown_cells() -> int:
	var count := 0
	for x: int in range(0, CELLS.x, 2):
		for y: int in range(0, CELLS.y, 2):
			count += 1 if _cut.get_pixel(x, y).r > 0.5 else 0
	return count


func take_hold(player: Player) -> void:
	pushed_by = player
	_fresh = true
	collision_layer = 0
	_grip.enabled = false
	player.hint_changed.emit("[E]  Let go of the mower")
	set_process(true)


func let_go() -> void:
	if pushed_by != null:
		pushed_by.hint_changed.emit("")
	pushed_by = null
	_grip.enabled = true
	_clear_the_way()


## Solid again once the player has stepped back.
func _clear_the_way() -> void:
	while is_inside_tree() and pushed_by == null and SuburbTown.of(self).distance_to_player(self) < 0.95:
		await get_tree().create_timer(0.3, false).timeout
	if pushed_by == null:
		collision_layer = 1


func _process(delta: float) -> void:
	if running:
		_left -= delta
		_body.position = Vector3(randf_range(-1, 1), randf_range(0, 1), randf_range(-1, 1)) * 0.0025
		if _left <= 0.0:
			_stop() # Out of gas. There is more next time.
	if pushed_by != null:
		_follow()
	elif not running:
		set_process(false)


func _follow() -> void:
	var player := pushed_by
	if not _fresh and Input.is_action_just_pressed(&"interact") or player.seat != null or player.station != null:
		let_go()
		return
	_fresh = false
	var before := global_position
	var ahead := Vector3.FORWARD.rotated(Vector3.UP, player.yaw)
	var next := player.global_position + ahead * AHEAD
	next.y = before.y
	if absf(player.global_position.y - before.y) > 0.4:
		let_go() # Not upstairs.
		return
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.44, 0.3, 0.5)
	query.shape = shape
	query.collision_mask = 1
	query.exclude = [player.get_rid(), get_rid()]
	query.transform = Transform3D(Basis(Vector3.UP, player.yaw), next + Vector3.UP * 0.35)
	if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
		if before.distance_to(next) > 0.9:
			let_go()
		return
	global_position = next
	rotation.y = player.yaw - (get_parent() as Node3D).global_rotation.y
	if running and before.distance_to(next) > 0.004:
		_mow(before, next, ahead)
	_engine.volume_db = -4.0 if before.distance_to(next) > 0.01 else -7.0


func _mow(from: Vector3, to: Vector3, way: Vector3) -> void:
	var shade := 1.0 if way.x + way.z * 1.01 > 0.0 else 0.0
	var steps := ceili(from.distance_to(to) / 0.1)
	for i: int in steps:
		var at := to_floor(from.lerp(to, float(i + 1) / steps))
		for across: float in [-0.22, 0.0, 0.22]:
			var spot := at + Vector2(-way.z, way.x) * across
			var cell := Vector2i(((spot - CORNER) / CELL).floor())
			if cell.x >= 0 and cell.y >= 0 and cell.x < CELLS.x and cell.y < CELLS.y:
				_cut.set_pixelv(cell, Color(1.0, shade, 0))
				_dirty = true
	if _dirty:
		_dirty = false
		_shown.update(_cut)


func to_floor(at: Vector3) -> Vector2:
	var local := (get_parent() as Node3D).to_local(at)
	return Vector2(local.x, local.z)


func _stop() -> void:
	running = false
	_engine.stop()
	sound("suburb_sputter", Vector3(0, 0.3, 0), -7.0)
	_cord.prompt = "Pull the cord"
	_body.position = Vector3.ZERO
