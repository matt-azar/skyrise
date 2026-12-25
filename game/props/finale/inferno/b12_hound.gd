class_name B12Hound
extends StaticBody3D
## Cerberus, in black stone, across the way out. tools/finale/land/b12_hound.py carves its parts.
## The origin is on the ground below its shoulders, and it looks to +Z.
##
## Each head follows the player until it is fed. Then it snaps shut, gnaws and sinks to the ground.
## `lie_down()` lets the whole beast down, and it becomes the way over: up the breast between the
## middle neck and the one on the right, along the spine and down behind.

signal has_lain_down
## Part of it has struck the ground there. `weight` is 1 for the trunk.
signal struck(at: Vector3, weight: float)

enum { HUNGRY, BITING, SINKING, DOWN }

const PART := "res://art/models/finale_rock/b12_%s.glb"
const NECK := preload("res://game/props/finale/inferno/b12_neck.gdshader")
const EYE := preload("res://game/props/finale/inferno/b12_eye.gdshader")
const K := 1.5 ## How large it is: everything below, and its models, are this much larger in the world.
const DOGS: Array[String] = ["a", "b", "c"] ## Tall ears, cropped ones, hanging ones. From the west to the east.
const HIPS := Vector3(0, 0.5, -7.6)
const RAISED := -0.175 # Radians the trunk is raised about the hips while it watches.
const BREAST := Vector3(0, 2.72, 0.35)
const BREAST_HANGS := 0.78
const HINGE := Vector3(0, -0.18, 0.42)
const SCALE := 1.16
const SOCKET: Array[Vector3] = [Vector3(-2.35, 2.0, 0.7), Vector3(-0.85, 2.3, 1.0), Vector3(2.3, 2.0, 0.7)] # Where the necks leave the trunk.
const LEAVES: Array[Vector3] = [Vector3(-0.35, 0.75, 0.75), Vector3(-0.05, 0.6, 1.0), Vector3(0.3, 0.7, 0.8)]
const WATCHES: Array[Vector3] = [Vector3(-4.4, 5.7, 4.4), Vector3(-0.5, 4.0, 6.3), Vector3(4.2, 4.8, 5.1)] # Where the heads are.
const LIES: Array[Vector3] = [Vector3(-5.0, 0.62, 4.6), Vector3(-1.9, 0.6, 7.0), Vector3(4.9, 0.62, 5.3)]
const FACES: Array[float] = [-0.6, -0.25, 0.45] # Which way each lies, in radians about Y.
const BITE := 0.09 ## Seconds.
const GNAWS := 1.7
const SINKS := 3.2
const LIES_DOWN := 4.6
const STRIKES := 0.707 # When the trunk hits the ground, as part of LIES_DOWN: with the thud in its sound.
const HEAD_STRIKES := 0.7 # The same for a head, as part of SINKS.
const THUD := 1.05 # Seconds into the sound of a head.

var state: Array[int] = [HUNGRY, HUNGRY, HUNGRY]
## Whether the player has earth in their hands. The heads lean toward it.
var tempted := 0.0

var _since: Array[float] = [0.0, 0.0, 0.0] # Seconds in this state.
var _sunk: Array[float] = [0.0, 0.0, 0.0]
var _open: Array[float] = [0.3, 0.3, 0.3]
var _aim: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY, Quaternion.IDENTITY]
var _barks: Array[float] = [3.0, 5.0, 8.0] # Seconds until each barks next.
var _heads: Array[Node3D] = []
var _jaws: Array[Node3D] = []
var _necks: Array[ShaderMaterial] = []
var _eyes: Array[ShaderMaterial] = []
var _skins: Array[ShaderMaterial] = []
var _rig := Node3D.new() # What is seen, K times as large.
var _hips := Node3D.new()
var _breast := Node3D.new()
var _lying := 0.0 # The trunk, from 0 to 1.
var _jolt := 0.0 # How far the heads are thrown up when the trunk strikes.
var _wants_down := false
var _time := 0.0
var _way_over: Array[CollisionShape3D] = []
var _guards: Array[CollisionShape3D] = []
var _growl: AudioStreamPlayer3D


func set_up() -> void:
	var base := global_position.y
	add_child(_rig)
	_rig.scale = Vector3.ONE * K
	_rig.add_child(_hips)
	_hips.position = HIPS
	_part("body", _hips, _skin(base)).position = -HIPS
	_hips.add_child(_breast)
	_breast.position = BREAST - HIPS
	_part("mane", _breast, _skin(base))
	for side: float in [1.0, -1.0]:
		var leg := _part("leg", _rig, _skin(base))
		leg.transform = Transform3D(Basis(Vector3.UP, side * 0.1).scaled(Vector3.ONE), Vector3(side * 2.75, 0.0, 1.3))
		leg.scale.x = side
	for i: int in 3:
		_add_head(i, base)
	_add_solids()
	_growl = AudioStreamPlayer3D.new()
	_growl.stream = Sounds.stream("loop_finale_b12_growl")
	_growl.bus = Sounds.ROOM_BUS
	_growl.unit_size = 7.0
	_growl.max_distance = 60.0
	_growl.position = Vector3(0, 5, 6)
	add_child(_growl)
	_growl.play()
	_pose(0.0)


## The middle of a mouth, in the world.
func mouth(i: int) -> Vector3:
	return _heads[i].to_global(Vector3(0, -0.2, 1.25))


func is_hungry(i: int) -> bool:
	return state[i] == HUNGRY


func how_many_fed() -> int:
	return state.filter(func(s: int) -> bool: return s != HUNGRY).size()


func is_down() -> bool:
	return _lying >= 1.0


## Earth has come into a mouth.
func feed(i: int) -> void:
	state[i] = BITING
	_since[i] = 0.0
	Sounds.play(self, "finale_b12_snap", to_local(mouth(i)), 4.0, [1.12, 0.88, 1.0][i])


func lie_down() -> void:
	_wants_down = true
	Sounds.play(self, "finale_b12_lie", Vector3(0, 2, 2), 5.0)


## As it is when the player comes back.
func lie_at_once() -> void:
	for i: int in 3:
		state[i] = DOWN
		_sunk[i] = 1.0
		_open[i] = 0.0
	_wants_down = true
	_lying = 1.0
	_settle()
	_pose(0.0)


## The trunk and heads as spheres, for the puddles to reflect.
func bulk() -> Array[Vector4]:
	var made: Array[Vector4] = []
	for head: Node3D in _heads:
		var at := head.to_global(Vector3(0, 0.1, 0.5))
		made.append(Vector4(at.x, at.y, at.z, 1.25 * K))
	var chest := _hips.to_global(Vector3(-1.6, 1.4, 7.6))
	made.append(Vector4(chest.x, chest.y, chest.z, 2.5 * K))
	made.append(Vector4(-chest.x, chest.y, chest.z, 2.5 * K))
	return made


func _process(delta: float) -> void:
	_time += delta
	if _wants_down and _lying < 1.0:
		var before := _lying
		_lying = minf(1.0, _lying + delta / LIES_DOWN)
		if before < STRIKES and _lying >= STRIKES:
			struck.emit(Vector3(0, 0.2, 5.6) * K, 1.0)
		if _lying >= 1.0:
			_settle()
			has_lain_down.emit()
	_pose(delta)


func _physics_process(_delta: float) -> void:
	# Whoever stands where a head comes down is moved aside.
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or is_down():
		return
	for i: int in 3:
		if state[i] == SINKING:
			var at := to_local(player.global_position) - (LIES[i] + Vector3(sin(FACES[i]), 0, cos(FACES[i])) * 1.2) * K
			at.y = 0.0
			if at.length() < 2.5 * K:
				var away := (at + Vector3(0, 0, 0.6)).normalized()
				player.move_and_collide(global_basis * away * 0.06)


func _pose(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var looks := _rig.to_local(player.global_position + Vector3.UP * 1.5) if player != null else Vector3(0, 1.5, 20)
	# It draws itself up, one shoulder gives way, and then all its weight comes down and heaves once.
	var gathers := smoothstep(0.0, 0.28, _lying) * smoothstep(0.5, 0.28, _lying)
	var falls := clampf((_lying - 0.25) / (STRIKES - 0.25), 0.0, 1.0)
	var trunk := pow(falls, 2.4) - 0.22 * gathers
	var after := maxf(0.0, _lying - STRIKES) / (1.0 - STRIKES)
	trunk -= 0.16 * sin(minf(after * 2.6, 1.0) * PI) * (1.0 - after)
	_hips.rotation.z = 0.075 * smoothstep(0.2, 0.52, _lying) * (1.0 - smoothstep(0.6, STRIKES + 0.03, _lying))
	_jolt = 0.34 * sin(minf(after * 3.4, 1.0) * PI) * (1.0 - after)
	var breath := sin(_time * 1.1) * 0.012 * (1.0 - trunk * 0.4)
	_hips.rotation.x = RAISED * (1.0 - trunk) - breath * (1.0 - trunk * 0.7)
	_breast.rotation.x = BREAST_HANGS * (1.0 - trunk) + breath
	for i: int in 3:
		_since[i] += delta
		_move_head(i, delta, looks)


func _move_head(i: int, delta: float, looks: Vector3) -> void:
	var t := _time * 0.6 + i * 2.1
	var wants := 0.34 + 0.07 * sin(_time * 1.7 + i * 1.9) # How far the jaw is open.
	var watching := WATCHES[i] + Vector3(sin(t) * 0.28, sin(t * 1.3) * 0.2, cos(t * 0.8) * 0.22)
	match state[i]:
		HUNGRY:
			wants += 0.24 * tempted
			watching += (looks - watching).normalized() * 0.55 * tempted
			_barks[i] -= delta
			if _barks[i] < 0.35: # It barks: open, shut.
				wants = 0.72 if _barks[i] > 0.17 else 0.12
				watching.z += 0.3 * sin(clampf(_barks[i] / 0.35, 0.0, 1.0) * PI)
			if _barks[i] < 0.0:
				_barks[i] = 5.0 + fposmod(_time * 7.3 + i * 3.1, 6.0)
				if looks.length() < 30.0:
					Sounds.play(self, "finale_b12_bark", watching * K, 2.0, [1.2, 0.8, 1.0][i])
		BITING:
			wants = 0.0 if _since[i] < 0.35 else 0.10 * maxf(0.0, sin((_since[i] - 0.35) * 13.0))
			watching += Vector3(sin(_since[i] * 24.0) * 0.16, -0.25, 0.3) * exp(-_since[i] * 2.2)
			if _since[i] > GNAWS:
				state[i] = SINKING
				_since[i] = 0.0
		SINKING:
			var was := _sunk[i]
			_sunk[i] = minf(1.0, _since[i] / SINKS)
			var sounds := HEAD_STRIKES - THUD / SINKS
			if was < sounds and _sunk[i] >= sounds:
				Sounds.play(self, "finale_b12_sink", LIES[i] * K, 2.0, [1.1, 0.85, 1.0][i])
			if was < HEAD_STRIKES and _sunk[i] >= HEAD_STRIKES:
				struck.emit(LIES[i] * K, 0.35)
			wants = 0.05 * maxf(0.0, sin(_since[i] * 8.0)) * (1.0 - _sunk[i])
			if _sunk[i] >= 1.0:
				state[i] = DOWN
		DOWN:
			wants = 0.015 + 0.012 * sin(_time * 1.1 + i)
	_open[i] = move_toward(_open[i], wants, delta * (9.0 if state[i] == BITING else 3.0 if _barks[i] < 0.4 else 0.9))
	# It nods, falls slowly at first and then all at once, and rebounds a little.
	var part := clampf(_sunk[i] / HEAD_STRIKES, 0.0, 1.0)
	var sunk := pow(part, 3.2)
	var over := maxf(0.0, _sunk[i] - HEAD_STRIKES) / (1.0 - HEAD_STRIKES)
	var at := watching.lerp(LIES[i], sunk) + Vector3(0, 0, 0.7) * sin(sunk * PI)
	at.y += 0.24 * absf(sin(over * TAU)) * pow(1.0 - over, 2.0) + 0.18 * sin(part * PI) * (1.0 - part)
	at.y += _jolt * [1.0, 0.7, 0.85][i] * sunk
	var way := (looks - watching).normalized()
	way.x = clampf(way.x, -0.75, 0.75)
	way.y = clampf(way.y, -0.75, 0.05)
	way.z = maxf(way.z, 0.35)
	var watch := Quaternion(Basis.looking_at(-way.normalized())) * Quaternion(Vector3.BACK, 0.06 * sin(t * 1.7 + i))
	_aim[i] = _aim[i].slerp(watch, 1.0 - exp(-2.2 * delta)) if delta > 0.0 else watch
	var rest := Quaternion(Vector3.UP, FACES[i]) * Quaternion(Vector3.RIGHT, 0.06 - 0.35 * _jolt + 0.3 * sin(over * PI) * (1.0 - over)) * Quaternion(Vector3.BACK, [0.12, -0.1, -0.16][i])
	var head := _heads[i]
	head.transform = Transform3D(Basis(_aim[i].slerp(rest, sunk)).scaled(Vector3.ONE * SCALE), at)
	_jaws[i].rotation.x = _open[i]
	var from := _hips.transform * (SOCKET[i] - HIPS)
	var ahead := head.basis.z.normalized()
	var reach := from.distance_to(at)
	var leaves := (_hips.basis * LEAVES[i]).lerp(Vector3(LIES[i].x - from.x, -0.6, LIES[i].z).normalized(), sunk).normalized()
	var neck := _necks[i]
	neck.set_shader_parameter(&"from", from - leaves * 0.6)
	neck.set_shader_parameter(&"out_of", from + leaves * reach * 0.38)
	neck.set_shader_parameter(&"into", at - ahead * reach * 0.36)
	neck.set_shader_parameter(&"to", at + ahead * 0.12)
	neck.set_shader_parameter(&"up_to", head.basis.y.normalized())
	_eyes[i].set_shader_parameter(&"awake", (1.0 - sunk) * (0.8 + 0.2 * sin(_time * 2.3 + i * 2.0)))
	_skins[i].set_shader_parameter(&"gullet", _open[i] * 1.6)


func _add_head(i: int, base: float) -> void:
	var skin := _skin(base)
	_skins.append(skin)
	var head := Node3D.new()
	_rig.add_child(head)
	_heads.append(head)
	_part("head_" + DOGS[i], head, skin)
	var jaw := Node3D.new()
	jaw.position = HINGE
	head.add_child(jaw)
	_jaws.append(jaw)
	_part("jaw_" + DOGS[i], jaw, skin)
	var glass := ShaderMaterial.new()
	glass.shader = EYE
	_eyes.append(glass)
	var ball := SphereMesh.new()
	ball.radius = 0.135
	ball.height = 0.27
	ball.radial_segments = 24
	ball.rings = 12
	for side: float in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		eye.mesh = ball
		eye.material_override = glass
		eye.position = Vector3(side * 0.35, 0.405, 0.985)
		eye.rotation = Vector3(0.12, side * 0.42, 0)
		head.add_child(eye)
	var hide := _skin(base)
	hide.shader = NECK
	_necks.append(hide)
	var neck := _part("neck", _rig, hide)
	neck.custom_aabb = AABB(Vector3(-8, -1, -3), Vector3(16, 11, 15))


func _skin(base: float) -> ShaderMaterial:
	var material := B12Weather.stone(Color("#2b2825"), base, 0.55)
	material.set_shader_parameter(&"hound", 1.0)
	material.set_shader_parameter(&"mud", Color("#33271b"))
	material.set_shader_parameter(&"rim", 0.1)
	return material


func _part(id: String, parent: Node3D, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var scene := (load(PART % id) as PackedScene).instantiate()
	node.mesh = (scene.get_node(^"part") as MeshInstance3D).mesh
	scene.free()
	node.material_override = material
	parent.add_child(node)
	return node


func _add_solids() -> void:
	# While it watches, nobody comes past.
	_guards.append(_block(Vector3(22, 9, 0.6), Vector3(0, 4.5, 4.2)))
	for side: float in [-1.0, 1.0]:
		_block(Vector3(1.1, 1.0, 5.4), Vector3(side * 3.05, 0.4, 3.9)).rotation.y = side * 0.1
		_way_over.append(_block(Vector3(5, 9, 16.5), Vector3(side * 6.1, 4.5, -4.8))) # Beside it, where only a fall would lead.
	_way_over.append(_solid("over"))
	for i: int in 3:
		var a := LIES[i]
		var b := SOCKET[i].lerp(LIES[i], 0.45)
		b.y = 1.0
		var neck := CapsuleShape3D.new()
		neck.radius = 0.72 * K
		neck.height = (a.distance_to(b) + 1.4) * K
		var solid := CollisionShape3D.new()
		solid.shape = neck
		solid.transform = Transform3D(Basis(Quaternion(Vector3.UP, (a - b).normalized())), (a + b) / 2.0 * K)
		add_child(solid)
		_way_over.append(solid)
		var head := _block(Vector3(1.5, 1.8, 2.7), a + Vector3(sin(FACES[i]), 0, cos(FACES[i])) * 1.0)
		head.rotation.y = FACES[i]
		_way_over.append(head)
	for solid: CollisionShape3D in _way_over:
		solid.disabled = true


func _settle() -> void:
	for solid: CollisionShape3D in _way_over:
		solid.set_deferred(&"disabled", false)
	for solid: CollisionShape3D in _guards:
		solid.set_deferred(&"disabled", true)
	_growl.stop()


func _solid(id: String) -> CollisionShape3D:
	var scene := (load(PART % id) as PackedScene).instantiate()
	var solid := CollisionShape3D.new()
	var faces := (scene.get_node(^"solid") as MeshInstance3D).mesh.get_faces()
	for i: int in faces.size():
		faces[i] *= K
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	solid.shape = shape
	scene.free()
	add_child(solid)
	return solid


func _block(size: Vector3, at: Vector3) -> CollisionShape3D:
	var solid := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size * K
	solid.shape = shape
	solid.position = at * K
	add_child(solid)
	return solid
