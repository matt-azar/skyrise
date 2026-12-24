class_name GymDustMop
extends Prop
## The wide dust mop on its hooks, and the dust. Walking with the mop leaves a clean
## stripe, and pushes balls along. The origin is on the floor by the wall; the dust
## lies over the court, wherever that is.

const SIZE := Vector2(9.2, 25.8) ## The dusty part of the court.
const CELL := 0.1
const COARSE := 4 ## Cells to one saved cell, each way.
const WIDE := 0.46 ## Half the mop's width.

var swept := 0.0 ## From 0 to 1.

var _image: Image
var _texture: ImageTexture
var _dust: MeshInstance3D
var _here: Node3D
var _use: Interactable
var _praised := false


func _ready() -> void:
	remember()
	add_to_group(&"gym_court_mop")
	_here = look()
	_here.position = Vector3(0, 0.0, 0.1)
	add_child(_here)
	_use = handle("Take the dust mop", Vector3(0.9, 1.7, 0.2), Vector3(0, 0.85, 0.12), _take)
	_image = Image.create_empty(roundi(SIZE.x / CELL), roundi(SIZE.y / CELL), false, Image.FORMAT_R8)
	_image.fill(Color.WHITE)
	_texture = ImageTexture.create_from_image(_image)
	FloorManager.when_complete(_lay_dust)


## Upright, with its head on the floor.
static func look() -> Node3D:
	var made := Node3D.new()
	var node := MeshInstance3D.new()
	var parts := [
		[Blocks.rounded_mesh(Vector3(WIDE * 2.0, 0.045, 0.13), 0.02, "#e9e2cf r1"), Vector3(0, 0.025, 0)],
		[Blocks.rounded_mesh(Vector3(WIDE * 2.0 - 0.06, 0.025, 0.07), 0.01, "#1f57b8 r0.8"), Vector3(0, 0.055, 0)],
	]
	for i: int in 24: # A fringe.
		for side: float in [-1.0, 1.0]:
			parts.append([Blocks.box_mesh(Vector3(0.026, 0.02, 0.03), "#d8cfb8 r1"), Vector3((i - 11.5) * 0.037, 0.011, side * 0.07)])
	node.mesh = GymCourtMeshes.merge(parts)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	made.add_child(node)
	var stick := MeshInstance3D.new()
	stick.name = "Stick"
	stick.mesh = Blocks.cylinder_mesh(Vector3(0.026, 1.0, 0.026), "maple")
	stick.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	made.add_child(stick)
	set_stick(made, Vector3(0, 0.06, 0), Vector3(0, 1.6, 0))
	return made


static func set_stick(mop: Node3D, from: Vector3, to: Vector3) -> void:
	var along := to - from
	var up := along.normalized()
	var across := up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	(mop.get_node(^"Stick") as Node3D).transform = Transform3D(Basis(across, up * along.length(), across.cross(up)), (from + to) / 2.0)


func _lay_dust() -> void:
	var court := GymCourt.of(self)
	if court == null:
		return
	_dust = MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = SIZE
	var film := ShaderMaterial.new()
	film.shader = load("res://game/props/gym/court_dust.gdshader") as Shader
	film.set_shader_parameter(&"left", _texture)
	sheet.material = film
	_dust.mesh = sheet
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dust.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	court.add_child(_dust)
	_dust.position = Vector3(-0.02, 0.011, 0)


func _take(player: Player) -> void:
	if _here.visible:
		_set_here(false)
		Hands.of(player).take(HeldMop.new(self))
	elif Hands.has(self, "dust_mop"):
		Hands.of(player).discard()
		_set_here(true)


func _set_here(here: bool) -> void:
	_here.visible = here
	_use.prompt = "Take the dust mop" if here else "Hang up the dust mop"
	sound("gym_court_kick", Vector3(0, 1.4, 0), -14.0, 1.5)


## Cleans under the mop: its middle and the way it lies, in the world.
func sweep(at: Vector3, across: Vector3) -> void:
	if _dust == null:
		return
	var middle := _dust.to_local(at)
	var side := _dust.global_basis.inverse() * across
	var changed := false
	for i: int in 15:
		for j: int in 3:
			var point := middle + side * WIDE * (i - 7) / 7.0 + side.cross(Vector3.UP) * (j - 1) * 0.07
			var cell := Vector2i(floori((point.x + SIZE.x / 2.0) / CELL), floori((point.z + SIZE.y / 2.0) / CELL))
			if cell.x >= 0 and cell.y >= 0 and cell.x < _image.get_width() and cell.y < _image.get_height() and _image.get_pixelv(cell).r > 0.0:
				_image.set_pixelv(cell, Color.BLACK)
				swept += 1.0 / (_image.get_width() * _image.get_height())
				changed = true
	if changed:
		_texture.update(_image)
	if swept > 0.94 and not _praised:
		_praised = true
		Captions.say(self, "That's the floor done. Mr. Abel would be pleased.")


func capture() -> Variant:
	var small := _image.duplicate() as Image
	small.resize(_image.get_width() / COARSE, _image.get_height() / COARSE, Image.INTERPOLATE_NEAREST)
	return {"left": Marshalls.raw_to_base64(small.get_data()), "swept": swept}


func restore(state: Variant) -> void:
	var small := Image.create_from_data(_image.get_width() / COARSE, _image.get_height() / COARSE, false, Image.FORMAT_R8, Marshalls.base64_to_raw(state.left))
	small.resize(_image.get_width(), _image.get_height(), Image.INTERPOLATE_NEAREST)
	_image.copy_from(small)
	_texture.update(_image)
	swept = state.swept
	_praised = swept > 0.94


## The mop in the player's hands, its head always on the floor ahead.
class HeldMop extends Held:
	var home: GymDustMop
	var _mop: Node3D
	var _player: Player
	var _last := Vector3.INF
	var _heading := 0.0
	var _hiss: AudioStreamPlayer3D

	func _init(from: GymDustMop) -> void:
		super(&"dust_mop", "Dust mop", Vector3(0.92, 0.07, 0.16))
		home = from
		_mop = GymDustMop.look()
		add_child(_mop)

	func _enter_tree() -> void:
		var held := get_parent() is Hands
		_mop.top_level = held
		_player = get_tree().get_first_node_in_group(&"player") as Player if held else null
		_last = Vector3.INF
		if held:
			_heading = _player.yaw
		else:
			_mop.transform = Transform3D.IDENTITY
			GymDustMop.set_stick(_mop, Vector3(0, 0.06, 0.03), Vector3(0, 0.03, 1.5))
			if _hiss != null:
				_hiss.stop()

	func _process(delta: float) -> void:
		if _player == null:
			return
		_mop.visible = is_visible_in_tree()
		_heading = lerp_angle(_heading, _player.yaw, 1.0 - exp(-7.0 * delta))
		var turn := Basis(Vector3.UP, _heading)
		var feet := _player.camera.global_position
		feet.y = _player.global_position.y
		var head := feet + turn * Vector3(0, 0, -1.15)
		var space := _player.get_world_3d().direct_space_state
		var chest := feet + Vector3.UP * 0.4
		var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(chest, head + Vector3.UP * 0.4 + turn * Vector3.FORWARD * 0.08, 1, [_player.get_rid()]))
		if not wall.is_empty():
			head = Vector3(wall.position.x, feet.y, wall.position.z) + turn * Vector3.BACK * 0.09
		var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(head + Vector3.UP * 0.6, head + Vector3.DOWN * 0.8, 1, [_player.get_rid()]))
		if not ground.is_empty():
			head.y = ground.position.y
		_mop.global_transform = Transform3D(turn, head)
		var grip := _player.camera.global_transform * Vector3(0.16, -0.4, -0.12)
		GymDustMop.set_stick(_mop, Vector3(0, 0.06, 0), _mop.to_local(grip))
		if _last.is_finite() and is_instance_valid(home):
			var moved := head.distance_to(_last)
			if moved > 0.03:
				for i: int in clampi(ceili(moved / 0.07), 1, 12):
					home.sweep(_last.lerp(head, (i + 1.0) / ceili(moved / 0.07)), turn.x)
				_last = head
			_push(turn, head)
			_sound(_player.velocity.length())
		else:
			_last = head

	func _push(turn: Basis, head: Vector3) -> void:
		var court := GymCourt.of(self)
		if court == null:
			return
		for ball: GymBall in court.balls:
			var off := turn.inverse() * (ball.global_position - head)
			if absf(off.x) < GymDustMop.WIDE + 0.04 and absf(off.z) < GymBall.RADIUS + 0.07 and off.y < 0.3 and off.z < 0.05:
				if not ball.is_awake():
					ball.wake()
					ball.resting = true
				var ahead := turn * Vector3.FORWARD
				var short := maxf(_player.velocity.dot(ahead) * 1.05 - ball.velocity.dot(ahead), 0.0)
				ball.velocity += ahead * short

	func _sound(speed: float) -> void:
		if _hiss == null:
			Sounds.set_up()
			_hiss = AudioStreamPlayer3D.new()
			_hiss.stream = Sounds.stream("loop_gym_court_mop")
			_hiss.bus = Sounds.ROOM_BUS
			_hiss.position = Vector3(0, -0.9, -0.5)
			add_child(_hiss)
		if speed > 0.4 and not _hiss.playing:
			_hiss.play()
		elif speed < 0.2 and _hiss.playing:
			_hiss.stop()
		_hiss.volume_db = lerpf(-34.0, -20.0, clampf(speed / 4.0, 0.0, 1.0))
