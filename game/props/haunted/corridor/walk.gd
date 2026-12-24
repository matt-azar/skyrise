class_name HauntedLongWalk
extends HauntedProp
## The long walk: pull the bell, and the corridor goes on for as long as you do.
##
## The corridor's walls repeat every 10 m. Walking east past `WRAP`, the player is
## moved back one repeat, and darkness a few meters off hides what does not match.
## Everything along the way is placed by its distance from the start, so nothing
## ever changes in view: a thing at 42 m stands at x = 12, then 2, then -8.
##
## It only starts with the bell. Turning back, opening a door or going into
## another room ends it at once.

signal passed(count: int)
signal ended(reached: bool)

const PERIOD := 10.0
const WRAP := 2.6
const LAST := 7
const LENGTH := WRAP + 18.9 + PERIOD * LAST
const TURN_BACK := 1.3 ## Meters walked the other way that end it.
const SHOWN := Vector2(-14.6, 9.8) ## What can be seen along x at some time.
const NORTH := -7.42
const SOUTH := -5.08
const DOORS: Array[float] = [-5.0, 5.0]
const PAPERED: Array[float] = [45.0, 55.0, 65.0]
const BLUE := Vector2(28.0, 71.0)
const LOW := Vector2(42.0, 66.0) ## Where the ceiling is at its lowest.
const MOTHS := Vector2(12.0, 48.0)
const MOTHS_IN_TEN := 36
const PHONE := 40.0
const WHEELCHAIR := 50.5
const TEA := 62.2
const WHISPERS: Array[float] = [33.0, 53.0, 67.5]
const DIR := "res://art/textures/haunted_corridor/"
const PIECES := "res://game/props/generated/haunted_corridor_%s.tscn"

var walking := false
var passes := 0

var _hall: Node3D ## Its children are placed in the floor's own coordinates.
var _dark: ShaderMaterial
var _veil: MeshInstance3D
var _hush: AudioStreamPlayer
var _furthest := 0.0
var _busy := false
var _tween: Tween
var _pictures: Array[HauntedWalkPicture] = []
var _own_works: Dictionary[HauntedWalkPicture, String] = {}
var _brackets: Array[HauntedBracket] = []
var _was_lit: Array[bool] = []
var _doors: Array[Door] = []
var _door_three: Door
var _pieces: Array[Node3D] = [] ## Everything that is only there during the walk.
var _paper: Array[Node3D] = []
var _slats: Array[MeshInstance3D] = []
var _moths: MultiMeshInstance3D
var _end: Node3D
var _far: Node3D
var _figure: MeshInstance3D
var _phone: HauntedWalkPhone
var _tea: HauntedWalkTea
var _chair: Node3D
var _voice: Voice
var _whispered := 0


func _ready() -> void:
	handle("Pull the bell", Vector3(0.16, 0.34, 0.12), Vector3(0, 1.45, 0.05), func(player: Player) -> void: start(player))
	tube([Vector3(0, 1.38, 0.03), Vector3(0, 1.2, 0.03), Vector3(0, 1.02, 0.032)], 0.006, "haunted_velvet_plum")
	lathe([Vector2(0, 0), Vector2(0.018, 0), Vector2(0.022, 0.05), Vector2(0.01, 0.07), Vector2(0, 0.075)], Vector3(0, 0.95, 0.032), "hotel_gold")
	_hall = pivot(Vector3.ZERO)
	_hall.transform = Transform3D(transform.basis, Vector3(position.x, 0, position.z)).affine_inverse()
	set_physics_process(false)
	_make_dark()
	FloorManager.when_complete(_gather)


## Meters from the start, as the corridor counts them.
func distance() -> float:
	return _x() + passes * PERIOD


func start(player: Player) -> void:
	if walking or _busy:
		return
	_busy = true
	sound("haunted_corridor_bell", Vector3(0, 2.4, 0), -5.0)
	var house := HauntedHouse.of(self)
	if house != null:
		house.gutter(player.global_position, 30.0, 3.0)
	Captions.say(self, "Walk to the end, please. Turn back whenever you like.", 4.5)
	await _blacken(1.0, 1.1)
	_set_out(player)
	await _blacken(0.0, 1.4)
	_busy = false


## Puts everything back. `reached` is true when the player found the room at the end.
func stop(reached := false) -> void:
	if not walking:
		return
	walking = false
	_busy = true
	set_physics_process(false)
	_phone.stop()
	if not reached:
		await _blacken(1.0, 0.18)
	_put_back()
	_busy = false
	ended.emit(reached)
	_blacken(0.0, 0.7)


func _set_out(player: Player) -> void:
	walking = true
	passes = 0
	_whispered = 0
	for door: Door in _doors:
		door.close(true)
	_was_lit.clear()
	for bracket: HauntedBracket in _brackets:
		_was_lit.append(bracket.lit)
		bracket.set_lit(true)
		bracket.flame.set(&"_own", 0.0) # Lamps 10 m apart have to flicker together.
	for picture: HauntedWalkPicture in _pictures:
		picture.lean(0.0)
	_set_away(true)
	for piece: Node3D in _pieces:
		_put(piece, true)
	_dress()
	_furthest = distance()
	_dark.set_shader_parameter(&"fog", 1.0)
	_hush.play()
	set_physics_process(true)
	if not player.stepped.is_connected(_on_stepped):
		player.stepped.connect(_on_stepped)


func _put_back() -> void:
	_dark.set_shader_parameter(&"fog", 0.0)
	_hush.stop()
	passes = 0
	for piece: Node3D in _pieces:
		_put(piece, false)
	for picture: HauntedWalkPicture in _pictures:
		picture.show_work(_own_works[picture])
	for i: int in _brackets.size():
		_brackets[i].flame.cold = false
		_brackets[i].flame.set(&"_own", randf() * 100.0)
		_brackets[i].set_lit(_was_lit[i])
	_set_away(false)
	var player := _player()
	if player != null and player.stepped.is_connected(_on_stepped):
		player.stepped.disconnect(_on_stepped)


func _physics_process(_delta: float) -> void:
	var player := _player()
	if player == null:
		return
	if _x() > WRAP and passes < LAST:
		passes += 1
		player.carry(_hall.global_basis * Vector3(-PERIOD, 0, 0))
		_dress()
		passed.emit(passes)
	var there := distance()
	_furthest = maxf(_furthest, there)
	_follow(there)
	if passes == LAST and _spot().z < -8.5 and absf(_x() - DOORS[1]) < 5.0:
		_finish()
	elif there < _furthest - TURN_BACK or _has_left():
		stop()


func _has_left() -> bool:
	for door: Door in _doors:
		if door.is_open and not (door == _door_three and passes == LAST):
			return true
	var at := _spot()
	return at.z > -4.7 or (at.z < -7.8 and passes < LAST) or absf(at.x) > 20.0 or absf(at.y) > 1.5


func _finish() -> void:
	var house := HauntedHouse.of(self)
	if house != null:
		house.memory["corridor_walks"] = int(house.memory.get("corridor_walks", 0)) + 1
		house.tell(&"walked", {"meters": roundi(LENGTH)})
	fact("haunted_long_walk")
	stop(true)


# --- What is where


## Every part shows what belongs at its distance from the start.
func _dress() -> void:
	var before := passes * PERIOD
	for picture: HauntedWalkPicture in _pictures:
		picture.show_work(_work_at(picture, picture.position.x + before))
	for bracket: HauntedBracket in _brackets:
		var at := bracket.position.x + before
		bracket.flame.cold = at > BLUE.x and at < BLUE.y
	for i: int in _paper.size():
		_put(_paper[i], (DOORS[i] + before) in PAPERED)
	for slat: MeshInstance3D in _slats:
		var tall := ceiling_at(slat.position.x + before)
		slat.position.y = tall + 0.03
		slat.rotation.z = atan(ceiling_at(slat.position.x + before + 0.5) - ceiling_at(slat.position.x + before - 0.5))
		slat.visible = tall < 2.795
	_place(_phone, PHONE)
	_place(_tea, TEA)
	_place(_chair, WHEELCHAIR)
	_put(_end, passes == LAST)
	_scatter(before)
	if passes == LAST and _door_three != null:
		var room := get_tree().get_first_node_in_group(HauntedChangingRoom.GROUP) as HauntedChangingRoom
		if room != null:
			room.show_set("end")
		_door_three.open(_door_three.to_global(Vector3(0, 0, 1)), true)


## The height of the ceiling at a distance from the start.
static func ceiling_at(there: float) -> float:
	return 2.8 - 0.46 * smoothstep(LOW.x - 6.0, LOW.x + 4.0, there) * (1.0 - smoothstep(LOW.y, LOW.y + 6.0, there))


func _work_at(picture: HauntedWalkPicture, there: float) -> String:
	if there >= 70.0:
		return "walk_8"
	if there >= 20.0:
		return "walk_%d" % clampi(1 + int((there - 20.0) / 7.0), 1, 7)
	if there >= 10.0:
		return "waugh" # All of them, disapproving.
	for other: HauntedWalkPicture in _pictures: # What hangs here in the ordinary corridor.
		if absf(other.position.x - there) < 0.2 and signf(other.position.z + 6.25) == signf(picture.position.z + 6.25):
			return _own_works[other]
	return _own_works[picture]


func _place(piece: Node3D, there: float) -> void:
	piece.position.x = there - passes * PERIOD
	_put(piece, piece.position.x > SHOWN.x and piece.position.x < SHOWN.y)


## Moths off the wallpaper, gathered round the lamps.
func _scatter(before: float) -> void:
	var swarm := _moths.multimesh
	for cell: int in 3:
		var first := SHOWN.x - 0.4 + cell * PERIOD
		var dice := RandomNumberGenerator.new()
		dice.seed = roundi((first + before) / PERIOD)
		for i: int in MOTHS_IN_TEN:
			var x := first + dice.randf() * PERIOD
			var there := x + before
			var north := dice.randf() < 0.5
			var y := 1.15 + dice.randf() * 1.3
			var thick := remap(absf(there - 30.0), 0.0, 18.0, 1.0, 0.1)
			var is_here := dice.randf() < thick and there > MOTHS.x and there < MOTHS.y
			var size := dice.randf_range(0.7, 1.4) if is_here else 0.0
			var turn := Basis(Vector3.UP, 0.0 if north else PI) * Basis(Vector3.BACK, dice.randf_range(-1.2, 1.2))
			swarm.set_instance_transform(cell * MOTHS_IN_TEN + i, Transform3D(turn.scaled(Vector3.ONE * size), Vector3(x, y, NORTH + 0.012 if north else SOUTH - 0.012)))
			swarm.set_instance_custom_data(cell * MOTHS_IN_TEN + i, Color(dice.randf(), 0, 0))
	_moths.visible = before + SHOWN.y > MOTHS.x and before + SHOWN.x < MOTHS.y


## Things that keep up with the player, and things that happen on the way.
func _follow(there: float) -> void:
	_far.position = Vector3(_x() + 14.5, 0, -6.25)
	_far.visible = there < 70.0 and _far.position.x < 19.5
	_figure.visible = there > 14.0
	_figure.scale = Vector3.ONE * lerpf(0.5, 1.35, smoothstep(14.0, 70.0, there))
	_phone.ring(there > PHONE - 9.0 and there < PHONE + 4.0)
	if _whispered < WHISPERS.size() and there > WHISPERS[_whispered]:
		_whispered += 1
		_voice.position = Vector3(_x() - 1.6, 1.6, -7.0 if _whispered % 2 else -5.5)
		_voice.speak("haunted_corridor/whisper_%d" % _whispered)


## Somebody walks half a beat behind, and takes one step more.
func _on_stepped(speed: float) -> void:
	if passes < 1 or passes >= LAST:
		return
	await get_tree().create_timer(0.31, false).timeout
	if walking:
		var near := lerpf(3.4, 1.4, clampf(passes / 6.0, 0.0, 1.0))
		Sounds.play(_hall, "step_hard_%d" % (randi() % 8), Vector3(_x() - near, 0.1, -6.1), remap(clampf(speed, 1.0, 5.2), 1.0, 5.2, -15.0, -7.0), 0.82)


# --- Making it


func _make_dark() -> void:
	_dark = ShaderMaterial.new()
	_dark.shader = load("res://game/props/haunted/corridor/dark.gdshader") as Shader
	_dark.render_priority = 100
	_veil = part(QuadMesh.new(), Vector3.ZERO)
	_veil.material_override = _dark
	_veil.custom_aabb = AABB(Vector3.ONE * -60.0, Vector3.ONE * 120.0)
	_veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_veil.visibility_range_end = 0.0
	_veil.visible = false
	_hush = AudioStreamPlayer.new()
	_hush.stream = Sounds.stream("loop_haunted_corridor_hush")
	_hush.volume_db = -14.0
	add_child(_hush)


func _gather() -> void:
	var house := get_parent()
	for node: Node in house.get_children():
		var at := (node as Node3D).position
		if at.z > -4.9 or at.z < -7.5 or absf(at.y - position.y) > 2.2:
			continue
		if node is HauntedWalkPicture and at.x > SHOWN.x and at.x < SHOWN.y:
			_pictures.append(node as HauntedWalkPicture)
			_own_works[node as HauntedWalkPicture] = (node as HauntedWalkPicture).work
		elif node is HauntedBracket:
			_brackets.append(node as HauntedBracket)
	for node: Node in house.get_parent().find_children("*", "Door", true, false):
		var at := _hall.to_local((node as Node3D).global_position)
		if at.z < -4.8 and at.z > -7.7 and absf(at.y) < 1.0:
			_doors.append(node as Door)
			if absf(at.x - DOORS[1]) < 0.3 and at.z < -7.0:
				_door_three = node as Door
	_make_pieces()


func _make_pieces() -> void:
	for x: float in [-PERIOD, PERIOD]: # Over the linen room's door and the way to the attic.
		_piece("breast", Vector3(x, 0, SOUTH + 0.005), PI)
	for x: float in DOORS:
		_paper.append(_piece("papered", Vector3(x, 0, NORTH), 0.0))
	_end = _piece("end", Vector3(8.0, 0, -6.25), -PI / 2.0)
	var hung := (load(PIECES % "picture") as PackedScene).instantiate() as HauntedWalkPicture
	hung.work = "walk_8"
	hung.position = Vector3(0, 1.72, 0.055)
	_end.add_child(hung)
	_phone = _piece("phone", Vector3(PHONE, 0.72, -7.1), 0.0) as HauntedWalkPhone
	_tea = _piece("tea", Vector3(TEA, 0, -7.12), 0.0) as HauntedWalkTea
	_chair = _piece("chair_empty", Vector3(WHEELCHAIR, 0, -6.75), -1.2)
	for i: int in 25:
		var slat := box(Vector3(1.01, 0.06, 2.38), Vector3(SHOWN.x + 0.3 + i, 2.9, -6.25), "haunted_ceiling", _hall)
		_slats.append(slat)
		_pieces.append(slat)
	_moths = MultiMeshInstance3D.new()
	_moths.multimesh = MultiMesh.new()
	_moths.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_moths.multimesh.use_custom_data = true
	var wings := PlaneMesh.new()
	wings.orientation = PlaneMesh.FACE_Z
	wings.size = Vector2.ONE * 0.085
	wings.subdivide_width = 1
	var dust := ShaderMaterial.new()
	dust.shader = load("res://game/props/haunted/corridor/moth.gdshader") as Shader
	dust.set_shader_parameter(&"picture", load(DIR + "moth.webp"))
	wings.material = dust
	_moths.multimesh.mesh = wings
	_moths.multimesh.instance_count = MOTHS_IN_TEN * 3
	_moths.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_hall.add_child(_moths)
	_pieces.append(_moths)
	_far = pivot(Vector3.ZERO, _hall)
	_pieces.append(_far)
	_sheet("far_window", Vector2(0.95, 1.9), Vector3(0, 1.35, 0), 101)
	_figure = _sheet("someone", Vector2(0.85, 1.7), Vector3(-0.3, 0.86, 0), 102)
	_voice = Voice.add_to(_hall, Vector3.ZERO, -4.0)
	for piece: Node3D in _pieces:
		_put(piece, false)


## A picture with a light of its own, seen through the darkness.
func _sheet(id: String, size: Vector2, at: Vector3, order: int) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_texture = load(DIR + id + ".webp") as Texture2D
	paint.albedo_color = Color(0.5, 0.5, 0.5)
	paint.render_priority = order
	quad.material = paint
	var made := part(quad, at, _far)
	made.rotation.y = -PI / 2.0
	return made


func _piece(id: String, at: Vector3, yaw: float) -> Node3D:
	var made := (load(PIECES % id) as PackedScene).instantiate() as Node3D
	made.position = at
	made.rotation.y = yaw
	_hall.add_child(made)
	Blocks.light_from_probes(made)
	_pieces.append(made)
	return made


## Shows a part and makes it solid, or neither.
func _put(piece: Node3D, there: bool) -> void:
	piece.visible = there
	piece.process_mode = Node.PROCESS_MODE_INHERIT if there else Node.PROCESS_MODE_DISABLED


func _set_away(away: bool) -> void:
	for node: Node in get_parent().get_children():
		if node is HauntedWheelchair:
			(node as HauntedWheelchair).put_away(away)
		elif node is HauntedCorridorWatcher:
			(node as HauntedCorridorWatcher).is_away = away


func _blacken(to: float, seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	_veil.visible = true
	_tween = create_tween()
	_tween.tween_method(func(now: float) -> void: _dark.set_shader_parameter(&"black", now), _dark.get_shader_parameter(&"black") if _dark.get_shader_parameter(&"black") != null else 0.0, to, seconds)
	_tween.tween_callback(func() -> void: _veil.visible = walking or to > 0.0)
	await _tween.finished


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


## Where the player is, in the floor's coordinates.
func _spot() -> Vector3:
	return _hall.to_local(_player().global_position)


func _x() -> float:
	return _spot().x
