class_name LabSaucerCabin
extends Node
## What is in the craft's room. Nothing in it is labeled, and all of it minds being
## looked at or touched: seats of three sizes, a dish that holds the city, hollows that
## keep a tune, buds that open, a bead that would like to be friends.

const FLOOR_Y := LabSaucerMesh.FLOOR_Y
const DISH := Vector3(0, 1.98, -2.42)
const SCALE := 1.0 / 9200.0 ## The city in the dish.
const TALL := 2.6 ## Heights are drawn larger than widths by this much.
const NOTES: Array[float] = [1.0, 1.125, 1.25, 1.40625, 1.5, 1.6875, 1.875]
const HOLLOWS: Array[float] = [214, 223, 232, 241, 119, 130, 141] ## Degrees round from the hatch.
const BUDS: Array[float] = [52, 308, 76]
const QUIET := 1.5 # Seconds before the craft answers a tune.

var craft: LabSaucerCraft
var things: Node3D ## All that is seen of them.
var relief: Node3D
var chair: Node3D
var big_seat: Seat
var small_seat: Seat
var hollows: Array[Interactable] = []
var dish: Interactable
var pane: Interactable
var bead: Interactable
var buds: Array[Bud] = []
var tune: Array[int] = []
var raised := false
var see_through := false
var friend := 0 ## How often the bead was touched.

var _lamps: Array[MeshInstance3D] = []
var _warm: Array[float] = []
var _bowl: MeshInstance3D
var _bead: MeshInstance3D
var _dots: MultiMesh
var _here: MeshInstance3D
var _seen_map := false
var _stand: Node3D # The dish on its stalk. It turns out of the way of who looks down.
var _relief_look := ShaderMaterial.new()
var _on_wall: Array[MeshInstance3D] = []
var _since := 0.0
var _playing: Array[int] = []
var _answer: Array[int] = []
var _next := 0.0
var _window := 0.0
var _stars := 0.0
var _up := 0.0
var _ripple := Vector4(0, 0, 0, -1)
var _shy := 0.0
var _clock := 0.0


## A bud on a stalk. It opens for whoever looks at it a while.
class Bud:
	var root: Node3D
	var petals: Array[Node3D] = []
	var heart: Node3D
	var handle: Interactable
	var open := 0.0
	var looked := 0.0
	var is_open := false
	var act := 0.0 # Seconds left of what its heart is doing.


func _init(owner_craft: LabSaucerCraft) -> void:
	craft = owner_craft


func _ready() -> void:
	things = craft.pivot(Vector3.ZERO, craft.body)
	things.name = "Things"
	chair = craft.pivot(LabSaucerCraft.CHAIR, things)
	craft.piece(&"chair", craft.flesh, chair)
	Blocks.add_shape(craft, "ChairShape", Vector3(0.56, 0.5, 0.56), LabSaucerCraft.CHAIR + Vector3(0, 0.25, 0))
	big_seat = _other_seat(Vector3(-2.62, FLOOR_Y, 0.1), 90.0, 1.32)
	small_seat = _other_seat(Vector3(2.35, FLOOR_Y, 0.1), 90.0, 0.62)
	_make_shelves()
	_make_dish()
	_make_buds()
	_bead = craft.ball(0.062, Vector3(0.9, FLOOR_Y + 1.4, 0.4), "#ffffff", things)
	_bead.mesh.surface_set_material(0, craft.flesh)
	bead = craft.handle("Touch", Vector3.ONE * 0.24, _bead.position, func(_by: Player) -> void: _befriend())
	pane = craft.handle("Rest a hand here", Vector3(0.12, 0.62, 0.8), Vector3(3.6, 2.75, 0), func(_by: Player) -> void:
		see_through = not see_through
		ripple(Vector3(3.98, 2.75, 0))
		craft.sound("lab_saucer_melt", Vector3(3.6, 2.75, 0), -8.0, 1.4 if see_through else 1.15))


## How bright the city in the dish is.
func dim(by: float) -> void:
	_relief_look.set_shader_parameter(&"dim", by)
	for piece: MeshInstance3D in _on_wall:
		piece.visible = craft.clear < 0.999


func _other_seat(at: Vector3, yaw: float, size: float) -> Seat:
	var root := craft.pivot(at, things)
	root.rotation.y = deg_to_rad(yaw + 180.0)
	root.scale = Vector3.ONE * size
	_on_wall.append(craft.piece(&"chair", craft.wall_flesh, root))
	Blocks.add_shape(craft, "SeatShape%d" % roundi(at.x), Vector3(0.6, 0.42, 0.6) * size, at + Vector3(0, 0.21 * size, 0))
	var made := Seat.new()
	made.position = at + Vector3(0, 0.44 * size, 0)
	made.rotation.y = deg_to_rad(yaw)
	made.size = Vector3(0.8, 0.95, 0.8) * maxf(size, 0.8)
	craft.add_child(made)
	# The space to point at stands on the cabin's floor, not on the hangar's.
	(made.get_child(0) as Node3D).position.y = made.size.y / 2.0 - 0.44 * size
	made.used.connect(func(_by: Player) -> void:
		craft.sound("lab_saucer_seat", at, -8.0, 0.75 if size > 1.0 else 1.5)
		ripple(at + Vector3(0, 1, 0)))
	return made


func _make_shelves() -> void:
	_on_wall.append(craft.piece(&"shelf_west", craft.wall_flesh, things))
	_on_wall.append(craft.piece(&"shelf_east", craft.wall_flesh, things))
	for i: int in 9:
		var angle := deg_to_rad([207, 217, 228, 239, 250, 110, 125, 139, 153][i])
		var way := Vector3(sin(angle), 0, cos(angle))
		var node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.75, 0.09, 0.66)
		node.shape = shape
		node.position = way * 3.42 + Vector3(0, 2.16, 0)
		node.rotation.y = angle
		craft.add_child(node)
	var outline: Array[Vector2] = [Vector2(0.105, 0.0), Vector2(0.115, 0.012), Vector2(0.10, 0.02), Vector2(0.07, 0.009), Vector2(0.0, 0.003)]
	for i: int in HOLLOWS.size():
		var angle := deg_to_rad(HOLLOWS[i])
		var at := Vector3(sin(angle), 0, cos(angle)) * 3.3 + Vector3(0, 2.205, 0)
		var lamp_mesh := craft.lathe(outline, at, "#ffffff", things)
		lamp_mesh.mesh = lamp_mesh.mesh.duplicate() as Mesh
		lamp_mesh.mesh.surface_set_material(0, craft.wall_flesh)
		_on_wall.append(lamp_mesh)
		_lamps.append(lamp_mesh)
		_warm.append(0.0)
		lamp_mesh.set_instance_shader_parameter(&"warm", 0.25)
		hollows.append(craft.handle("Rest a hand here", Vector3(0.24, 0.16, 0.24), at + Vector3(0, 0.07, 0), func(_by: Player) -> void: touch(i)))


func _make_dish() -> void:
	var stalk := LabSaucerMesh.smooth_limb([Vector4(0, FLOOR_Y - 0.02, -2.62, 0.30), Vector4(0, FLOOR_Y + 0.015, -2.62, 0.24), Vector4(0, FLOOR_Y + 0.09, -2.62, 0.10), Vector4(0, FLOOR_Y + 0.28, -2.58, 0.06),
			Vector4(0, FLOOR_Y + 0.46, -2.42, 0.06), Vector4(0, DISH.y - 0.02, DISH.z, 0.13)], 16)
	_stand = craft.pivot(Vector3(0, 0, LabSaucerCraft.CHAIR.z), things)
	var home := Vector3(0, 0, -LabSaucerCraft.CHAIR.z)
	craft.part(LabSaucerMesh.mesh(stalk, craft.flesh), home, _stand)
	var outline := PackedVector2Array([Vector2(0, -0.05), Vector2(0.17, -0.045), Vector2(0.30, -0.02), Vector2(0.362, 0.022), Vector2(0.368, 0.034), Vector2(0.357, 0.04), Vector2(0.342, 0.03), Vector2(0.32, 0.012), Vector2(0.0, 0.006)])
	_bowl = craft.part(Shapes.lathe(outline, craft.flesh, 48), DISH + home, _stand)
	Blocks.add_shape(craft, "DishShape", Vector3(0.52, 0.62, 0.52), Vector3(0, FLOOR_Y + 0.31, DISH.z))
	relief = craft.pivot(DISH + home + Vector3(0, 0.016, 0), _stand)
	relief.scale.y = 0.001
	relief.visible = false
	dish = craft.handle("Touch", Vector3(0.66, 0.14, 0.66), DISH + Vector3(0, 0.03, 0), func(_by: Player) -> void:
		raised = not raised
		ripple(DISH)
		craft.sound("lab_saucer_answer", DISH, -8.0, 0.75 if raised else 0.5))


## The city in points of light, once the craft has worked it out.
func _show_map() -> void:
	_seen_map = true
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	_relief_look.shader = load("res://game/props/secret_lab/saucer_relief.gdshader")
	box.material = _relief_look
	many.mesh = box
	var cells := craft.map.relief
	many.instance_count = cells.size() / 3
	var buffer := PackedFloat32Array()
	var wide := LabSaucerMap.COARSE * SCALE * 0.82
	for i: int in range(0, cells.size(), 3):
		var tall := maxf(cells[i + 2] * SCALE * TALL, 0.0012)
		var at := on_dish(Vector3(cells[i], 0, cells[i + 1]))
		buffer.append_array([wide, 0, 0, at.x, 0, tall, 0, tall / 2.0, 0, 0, wide, at.z])
	many.buffer = buffer
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	relief.add_child(node)
	_dots = MultiMesh.new()
	_dots.transform_format = MultiMesh.TRANSFORM_3D
	_dots.use_colors = true
	var dot := SphereMesh.new()
	dot.radius = 0.007
	dot.height = 0.014
	dot.radial_segments = 10
	dot.rings = 5
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	dot.material = paint
	_dots.mesh = dot
	_dots.instance_count = LabSaucerSignals.PLACES.size()
	var lights := MultiMeshInstance3D.new()
	lights.multimesh = _dots
	relief.add_child(lights)
	var tower := craft.box(Vector3(0.006, 1.0, 0.006), Vector3(0, 0, 0), "#ffe6bd g1.5", relief)
	tower.scale.y = LabSaucerMap.TOWER_TOP * SCALE * TALL
	tower.position = on_dish(Vector3.ZERO) + Vector3(0, tower.scale.y / 2.0, 0)
	_here = craft.ball(0.011, Vector3.ZERO, "#ffffff g2", relief)


static func on_dish(at: Vector3) -> Vector3:
	return Vector3((at.x - 200.0) * SCALE, at.y * SCALE * TALL, (at.z + 400.0) * SCALE)


func _make_buds() -> void:
	var petal := _petal()
	for i: int in BUDS.size():
		var bud := Bud.new()
		var angle := deg_to_rad(BUDS[i])
		var way := Vector3(sin(angle), 0, cos(angle))
		var at := way * 3.0 + Vector3(0, FLOOR_Y, 0)
		var foot := at + way * 0.2
		var stalk := LabSaucerMesh.smooth_limb([Vector4(foot.x, at.y - 0.02, foot.z, 0.19), Vector4(foot.x, at.y + 0.012, foot.z, 0.15), Vector4(foot.x, at.y + 0.07, foot.z, 0.06),
				Vector4(foot.x, at.y + 0.3, foot.z, 0.03), Vector4(at.x + way.x * 0.08, at.y + 0.62, at.z + way.z * 0.08, 0.026), Vector4(at.x, at.y + 0.86, at.z, 0.04), Vector4(at.x, at.y + 0.93, at.z, 0.075), Vector4(at.x, at.y + 0.95, at.z, 0.0)], 14)
		_on_wall.append(craft.part(LabSaucerMesh.mesh(stalk, craft.wall_flesh), Vector3.ZERO, things))
		bud.root = craft.pivot(at + Vector3(0, 0.92, 0), things)
		for j: int in 5:
			var hinge := craft.pivot(Vector3.ZERO, bud.root)
			hinge.rotation.y = TAU * j / 5.0
			var leaf := craft.part(petal, Vector3(0, 0, 0.05), hinge)
			bud.petals.append(leaf)
			_on_wall.append(leaf)
		bud.heart = craft.pivot(Vector3(0, 0.12, 0), bud.root)
		bud.handle = craft.handle(["Breathe on it", "Let go of it", "Hold a hand over it"][i], Vector3(0.3, 0.34, 0.3), at + Vector3(0, 1.06, 0), func(_by: Player) -> void: _stir(i))
		bud.handle.enabled = false
		buds.append(bud)
		Blocks.add_shape(craft, "BudShape%d" % i, Vector3(0.16, 1.1, 0.16), at + Vector3(0, 0.55, 0))
	# A clock of light, like a dandelion's.
	var seeds := MultiMesh.new()
	seeds.transform_format = MultiMesh.TRANSFORM_3D
	var seed_look := ShaderMaterial.new()
	seed_look.shader = load("res://game/props/secret_lab/saucer_seeds.gdshader")
	var spoke := BoxMesh.new()
	spoke.size = Vector3(0.0016, 0.0016, 0.10)
	spoke.subdivide_depth = 5
	spoke.material = seed_look
	seeds.mesh = spoke
	seeds.instance_count = 90
	var buffer := PackedFloat32Array()
	for i: int in 90: # Evenly over a ball
		var y := 1.0 - (i + 0.5) / 45.0
		var around := i * 2.39996
		var out := Vector3(cos(around) * sqrt(1.0 - y * y), y, sin(around) * sqrt(1.0 - y * y))
		var turned := Basis.looking_at(-out, Vector3.UP if absf(out.y) < 0.95 else Vector3.RIGHT)
		for row: int in 3:
			buffer.append_array([turned.x[row], turned.y[row], turned.z[row], out[row] * 0.055])
	seeds.buffer = buffer
	var head := MultiMeshInstance3D.new()
	head.multimesh = seeds
	head.custom_aabb = AABB(Vector3.ONE * -1.5, Vector3.ONE * 3.0)
	buds[0].heart.add_child(head)
	var stone := craft.ball(0.055, Vector3.ZERO, "#ffffff", buds[1].heart)
	stone.mesh = Shapes.sphere(Vector3(0.12, 0.07, 0.10), craft.stone, 24)
	craft.ball(0.045, Vector3.ZERO, "#ffc9a0 g0.8", buds[2].heart)


func _petal() -> ArrayMesh:
	var rows: Array[PackedVector3Array] = []
	for i: int in 9:
		var k := i / 8.0
		var row := PackedVector3Array()
		var wide := 0.085 * pow(sin(PI * clampf(k * 0.92 + 0.06, 0.0, 1.0)), 0.8)
		for j: int in 13:
			var angle := TAU * j / 12.0
			row.append(Vector3(cos(angle) * wide, 0.27 * k + sin(angle) * 0.002, 0.07 * sin(k * PI * 0.9) - 0.05 * k - 0.25 * wide * wide * cos(angle) * cos(angle) / 0.085 + sin(angle) * 0.006))
		rows.append(row)
	return LabSaucerMesh.mesh(LabSaucerMesh.sheet(rows, true), craft.wall_flesh)


## Somebody has come in.
func greet() -> void:
	craft.sound("lab_saucer_breath", LabSaucerCraft.PIVOT, -6.0)
	ripple(Vector3(0, FLOOR_Y, 2.9))


func ripple(at: Vector3) -> void:
	_ripple = Vector4(at.x, at.y, at.z, 0.0)


# The hollows

func touch(i: int) -> void:
	_play(i, -3.0)
	if _playing.is_empty():
		tune.append(i)
		if tune.size() > 12:
			tune.pop_front()
		_since = 0.0


func _play(i: int, volume: float) -> void:
	_warm[i] = 1.0
	craft.sound("lab_saucer_touch", hollows[i].position, volume, NOTES[i])
	ripple(hollows[i].position)


func _reply() -> void:
	if not _answer.is_empty() and tune == _answer: # They gave its own tune back.
		_answer = []
		_playing = [0, 2, 4, 6, 4, 2, 0]
		for bud: Bud in buds:
			bud.looked = 1.6
		craft.send_pulse()
		craft.sound("lab_saucer_answer", LabSaucerCraft.PIVOT, -4.0)
	else: # Backward, and the last one goes up. It is a question.
		_playing = tune.duplicate()
		_playing.reverse()
		if _playing.size() > 6:
			_playing = _playing.slice(0, 6)
		_playing[-1] = mini(_playing[-1] + 1, NOTES.size() - 1)
		_answer = _playing.duplicate()
	tune = []
	_next = 0.0


# The rest

func _befriend() -> void:
	friend += 1
	_shy = 3.5
	craft.sound("lab_saucer_touch", _bead.position, -6.0, 2.0 + 0.25 * (friend % 4))
	ripple(_bead.position)


func _stir(i: int) -> void:
	var bud := buds[i]
	if bud.act > 0.0:
		return
	bud.act = [6.0, 7.0, 5.0][i]
	craft.sound(["lab_saucer_breath", "lab_saucer_lift", "lab_saucer_beat"][i], bud.root.position, [-10.0, -12.0, -2.0][i], [1.7, 1.6, 1.0][i])


func tick(delta: float, player: Player, inside: bool) -> void:
	_clock += delta
	var flying := craft.flight.is_out()
	if not (inside or flying):
		return
	if craft.map.is_ready and not _seen_map:
		_show_map()
	if _ripple.w >= 0.0:
		_ripple.w += delta * 3.4
		if _ripple.w > 7.0:
			_ripple.w = -1.0
	_window = move_toward(_window, 1.0 if see_through else 0.0, delta / 1.4)
	_stars = move_toward(_stars, 1.0 if big_seat.sitter != null else 0.0, delta / 2.5)
	craft.room_look.set_shader_parameter(&"ripple", _ripple)
	craft.room_look.set_shader_parameter(&"window", smoothstep(0.0, 1.0, _window))
	craft.room_look.set_shader_parameter(&"stars", smoothstep(0.0, 1.0, _stars))
	_tick_hollows(delta)
	_tick_dish(delta, flying)
	if flying:
		chair.rotation.y = lerp_angle(chair.rotation.y, 0.0, 1.0 - exp(-4.0 * delta))
		chair.scale = chair.scale.lerp(Vector3.ONE, 1.0 - exp(-4.0 * delta))
		_bead.position = _bead.position.lerp(Vector3(0.95 + 0.05 * sin(_clock * 0.7), 2.2 + 0.05 * sin(_clock * 1.3), -1.75), 1.0 - exp(-2.0 * delta))
		return
	_tick_chair(delta, player)
	_tick_buds(delta, player)
	_tick_bead(delta, player)


func _tick_hollows(delta: float) -> void:
	_since += delta
	if _playing.is_empty():
		if not tune.is_empty() and _since > QUIET:
			_reply()
	else:
		_next -= delta
		if _next <= 0.0:
			_next = 0.34
			_play(_playing.pop_front(), -7.0)
			_since = 0.0
	for i: int in _lamps.size():
		if _warm[i] > 0.0:
			_warm[i] = maxf(_warm[i] - delta * 0.8, 0.0)
			_lamps[i].set_instance_shader_parameter(&"warm", 0.25 + 1.6 * _warm[i])


func _tick_dish(delta: float, flying: bool) -> void:
	var wanted := 1.0 if raised or flying else 0.0
	var aside := smoothstep(-0.45, -0.85, craft.flight.aim.y) * 1.25 if craft.flight.is_away() else 0.0
	_stand.rotation.y = lerpf(_stand.rotation.y, -aside, 1.0 - exp(-4.0 * delta))
	if _seen_map and not is_equal_approx(_up, wanted):
		_up = move_toward(_up, wanted, delta / 1.6)
	relief.visible = _up > 0.0
	if not relief.visible:
		return
	relief.scale.y = maxf(smoothstep(0.0, 1.0, _up), 0.001)
	relief.rotation.y = -craft.flight.turned - _stand.rotation.y if flying else 0.0
	var lab := SecretLab.of(craft)
	for i: int in LabSaucerSignals.PLACES.size():
		var place: Dictionary = LabSaucerSignals.PLACES[i]
		var found := lab != null and LabSaucerSignals.is_found(lab, String(place.id))
		var beat := 1.0 if found else 0.55 + 0.45 * sin(_clock * 2.5 + i)
		_dots.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (1.25 if found else 0.8 + 0.4 * beat)), on_dish(place.at) + Vector3(0, 0.012, 0)))
		_dots.set_instance_color(i, Color(1.0, 0.86, 0.66) if found else Color(0.85, 0.75, 1.0) * (0.5 + beat))
	_here.position = on_dish(craft.body.global_position)
	_here.visible = flying


func _tick_chair(delta: float, player: Player) -> void:
	var at := craft.to_local(player.global_position) - LabSaucerCraft.CHAIR
	var near := Vector2(at.x, at.z).length()
	# It waits a little too wide and low, turned to whoever comes, and then gets it right.
	var fits := smoothstep(2.4, 1.15, near)
	var easing := 1.0 - exp(-2.2 * delta)
	chair.scale = chair.scale.lerp(Vector3(1.22, 0.74, 1.22).lerp(Vector3.ONE, fits), easing)
	chair.rotation.y = lerp_angle(chair.rotation.y, atan2(-at.x, -at.z) * (1.0 - fits) if near > 0.2 else 0.0, easing)


func _tick_buds(delta: float, player: Player) -> void:
	var eye := player.camera.global_position
	var look := -player.camera.global_basis.z
	for i: int in buds.size():
		var bud := buds[i]
		var way := bud.root.global_position + Vector3(0, 0.12, 0) - eye
		var seen := way.length() < 2.4 and look.dot(way.normalized()) > 0.94
		bud.looked = clampf(bud.looked + (delta if seen else -delta * 0.35), 0.0, 1.6)
		var now := bud.is_open
		if bud.looked > 0.7:
			now = true
		elif bud.looked <= 0.0 and way.length() > 2.6:
			now = false
		if now != bud.is_open:
			bud.is_open = now
			craft.sound("lab_saucer_petal", bud.root.position, -10.0, 1.0 if now else 0.8)
		bud.open = move_toward(bud.open, 1.0 if bud.is_open else 0.0, delta / 1.1)
		bud.handle.enabled = bud.open > 0.6
		var spread := smoothstep(0.0, 1.0, bud.open)
		for petal: Node3D in bud.petals:
			petal.rotation.x = lerpf(-0.10, 1.05, spread)
		bud.heart.visible = bud.open > 0.02
		bud.act = maxf(bud.act - delta, 0.0)
		_tick_heart(i, bud, spread)


func _tick_heart(i: int, bud: Bud, spread: float) -> void:
	match i:
		0:
			var gone := 1.0 - bud.act / 6.0 if bud.act > 0.0 else 1.0
			var away := sin(smoothstep(0.0, 1.0, gone) * PI) if bud.act > 0.0 else 0.0
			var look := ((bud.heart.get_child(0) as MultiMeshInstance3D).multimesh.mesh as BoxMesh).material as ShaderMaterial
			look.set_shader_parameter(&"away", away)
			bud.heart.scale = Vector3.ONE * lerpf(0.3, 1.0, spread)
		1: # A stone that has forgotten which way is down.
			var t := 7.0 - bud.act
			var up := 0.0
			if bud.act > 0.0:
				up = 1.75 * smoothstep(0.0, 3.0, t) * (1.0 - smoothstep(4.5, 7.0, t))
			bud.heart.position.y = 0.12 + up + 0.008 * sin(_clock * 1.4)
			bud.heart.rotation = Vector3(up * 0.6, _clock * 0.4 + up * 2.0, 0)
		2: # Something asleep, and glad of the company.
			var beat := pow(maxf(sin(_clock * (5.5 if bud.act > 0.0 else 2.6)), 0.0), 6.0)
			bud.heart.scale = Vector3.ONE * (1.0 + 0.16 * beat) * lerpf(0.5, 1.25 if bud.act > 0.0 else 1.0, spread)


func _tick_bead(delta: float, player: Player) -> void:
	_shy = maxf(_shy - delta, 0.0)
	var look := player.camera.global_basis
	var at := craft.to_local(player.camera.global_position)
	var goal := at - Vector3(look.z.x, 0, look.z.z).normalized() * 1.15 + look.x * (0.62 + 0.12 * sin(_clock * 0.6))
	goal.y = LabSaucerMesh.FLOOR_Y + 1.42 + 0.1 * sin(_clock * 1.1)
	if _shy > 0.0:
		goal = Vector3(sin(_clock * 2.6) * 1.7, FLOOR_Y + 2.0 + 0.3 * sin(_clock * 4.0), cos(_clock * 2.6) * 1.7)
	var flat := Vector2(goal.x, goal.z).limit_length(2.5)
	goal = Vector3(flat.x, goal.y, flat.y)
	_bead.position = _bead.position.lerp(goal, 1.0 - exp(-(2.4 if _shy > 0.0 else 1.1) * delta))
	bead.position = _bead.position
	_bead.set_instance_shader_parameter(&"warm", 0.7 + 0.25 * sin(_clock * 2.0) + _shy * 0.5)


func capture() -> Dictionary:
	return {"map": raised, "window": see_through, "friend": friend}


func restore(state: Dictionary) -> void:
	raised = bool(state.get("map", false))
	see_through = bool(state.get("window", false))
	friend = int(state.get("friend", 0))
