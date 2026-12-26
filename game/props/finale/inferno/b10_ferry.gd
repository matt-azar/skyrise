class_name B10Ferry
extends FinaleAct
## The ferry over Acheron. The ferryman stands at the end of the jetty and holds out his pole.
## Whoever takes it steps into the boat and crosses by their own strokes. The boat glides
## between them. The castle is in sight all the way, small at first. Leaves fall on the water. Under the
## mouth of the hollow the mist closes in, the ground shakes and all turns red. Then it opens on the far
## shore, past those who have waded in. There the boat drifts back without the player.
##
## The lights and the fog go with the player: `look.far` in data/finale/looks/inferno_1.json has
## those of the far side, and `look.river` the mist between.
##
## For somebody who comes again by the elevator, the boat waits as it did the first time. Once
## the whole journey is done it also waits on the far side, for the way back.

enum { MOORED, STEPPING, ROWING, LANDING, AWAY }

const BERTH := 2.7 # The boat lies this far east of the jetties, and crosses straight.
const FROM := 64.4 # Where the middle of the boat is at each end.
const TO := 119.2
const DECK := 0.07 # Over the water.
const STAND := -2.35 # Where the boatman stands, from the middle of the boat.
const STROKE := 2.7 ## Seconds for one stroke, and before another can follow.
const REST := 0.9
const PUSH := 2.75
const DRAG := 0.42
const SHAKES_AT := 0.42 # Of the way over.
const POLE := 5.4
const HELD := Vector3(-0.241, -0.08, 0.523) # The pole's foot, from the ferryman's feet, and how far it leans, so that it goes
const HELD_LEANS := 0.06 # through his right hand: see "b10_ferryman" in tools/finale/figures/b10.py.
const HIDDEN := 91.0 # The middle of the river. The rooms of the castle are only drawn beyond it.
const IN_SIGHT := 30.0 # From here on the far shore can be seen, first through the great gate,
const LOST := 113.0 # and up to here the near one.
const SAFE: Array[Vector3] = [Vector3(0, -3.35, 59.5), Vector3(0, -3.35, 121.5)]
const THROUGH := 51.0 # Where the passage of the great gate ends.
const HALF := 2.3
const WITHIN := 178.0 # Past the last of the seven walls.
const HOUSE_NEAR := 170.0
const SEEN_IN := 12.5 # How far through the windows furniture is drawn.
const SEEN_WITHIN := 17.0 # And from room to room.

var state := MOORED
## How far over the river the boat is, from 0 to 1, and which way it goes.
var over := 0.0
var way := 1.0

var _data: Dictionary
var _speed := 0.0
var _stroke := -1.0 # Seconds since the stroke began, or below 0 between strokes.
var _strokes := 0
var _rest := 0.0
var _time := 0.0
var _boat: Node3D
var _pole: Node3D
var _ferryman: Node3D
var _take: Interactable
var _solid: CollisionShape3D
var _was := 0.0 # The boat between two steps.
var _now := 0.0
var _shake := 0.0
var _shook := false
var _shaken: Tween
var _lights_at := INF
var _lands: Array[Array] = [[], [], []] # Of the near shore, of the far one, and the rooms there.
var _sides := Vector2i(-1, -1)
var _across: Array[Node3D] = [] # What is only seen through the gate from its other side.
var _behind: Array[Node3D] = [] # What can't be seen from most of the lawn, or from the house.
var _furniture: Array[Node3D] = []
var _water: AudioStreamPlayer3D
var _wind: AudioStreamPlayer3D
var _voices: AudioStreamPlayer3D


func focus() -> Vector3:
	var lamp_ := get_tree().get_first_node_in_group(&"b10_lamp") as B10Lamp
	if lamp_ != null and lamp_.is_waiting():
		return lamp_.to_global(B10Lamp.HAND)
	if state != MOORED:
		return to_global(Vector3(0, 1.0, 190))
	if player_at().z < float(_data.gate) - 2.0:
		return to_global(Vector3(0, 1.0, float(_data.gate) + 2.0))
	return _take.global_position


func _build() -> void:
	_data = B10Scene.data()
	var old := FinaleFigures.stone(Color("#4c504a"), 0.8, 0.0, 0.15)
	old.set_shader_parameter(&"seen", B10Scene.BEHIND_THE_GATE)
	_ferryman = FinaleFigures.one("b10_ferryman", old)
	_ferryman.position = Vector3(-0.75, float(_data.jetty) - 0.02, 64.7)
	_ferryman.rotation.y = PI - 0.35
	add_child(_ferryman)
	var oak := FinaleFigures.stone(Color("#37332c"), 0.7, 0.0, 0.0)
	oak.set_shader_parameter(&"seen", Vector2(0.0, 0.8))
	_boat = pivot(Vector3.ZERO)
	B10Scene.carved("b10_boat", oak, _boat)
	var soul := FinaleFigures.stone(Color("#454843"), 0.9, 0.0, 0.1)
	soul.set_shader_parameter(&"seen", B10Scene.BEHIND_THE_GATE)
	for seat: Vector3 in [Vector3(0.12, 0.03, 0.46), Vector3(-0.1, 0.07, 1.86)]:
		var passenger := FinaleFigures.one("b10_seated_soul", soul)
		passenger.position = seat
		passenger.rotation.y = 0.15 * signf(seat.x)
		passenger.scale = Vector3.ONE * 0.92
		_boat.add_child(passenger)
	_solid = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0, 2.4, 7.7)
	_solid.shape = shape
	add_child(_solid)
	_block(Vector3(0.6, 1.9, 0.6), _ferryman.position + Vector3.UP * 0.95)
	_pole = pivot(Vector3.ZERO)
	var shaft := part(Shapes.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0.012, POLE * 0.33, 0.01), Vector3(-0.008, POLE * 0.7, 0.0), Vector3(0, POLE, 0.006)]), 0.026, Blocks.material("wood")), Vector3.ZERO, _pole)
	shaft.material_override = FinaleFigures.stone(Color("#3b352b"), 0.7, 0.0, 0.0)
	_take = handle("Take the pole", Vector3(0.7, 1.9, 0.7), Vector3.ZERO, func(_player: Player) -> void: _step_in())
	_water = loop("loop_b10_river", Vector3(0, _data.water, 70), -10.0, 60.0)
	_wind = loop("loop_b10_wind", Vector3(0, 6, 30), -14.0, 90.0)
	_voices = loop("loop_b10_sighs", Vector3(0, -1, 56), -14.0, 45.0)
	for speaker: AudioStreamPlayer3D in [_water, _wind, _voices]:
		speaker.play()
	_moor(0.0)
	FloorManager.when_complete(_find_lands)


func _show_done() -> void:
	pass # The boat is moved to whoever needs it, in `_physics_process`.


## A place in the boat, in this prop's own space.
func aboard(at: Vector3) -> Vector3:
	return Vector3(BERTH, float(_data.water), lerpf(FROM, TO, over)) + Basis(Vector3.UP, 0.0 if way > 0.0 else PI) * at


func strokes() -> int:
	return _strokes


func _moor(at: float) -> void:
	state = MOORED
	over = at
	way = 1.0 if at < 0.5 else -1.0
	_was = at
	_now = at
	_speed = 0.0
	_stroke = -1.0
	_boat.visible = true
	_solid.disabled = false
	_solid.position = aboard(Vector3(0, 0.9, 0))
	_take.enabled = true
	_pole.visible = true
	if way > 0.0: # In the ferryman's hand.
		_pole.transform = _ferryman.transform * Transform3D(Basis.from_euler(Vector3(HELD_LEANS, 0, 0)), HELD)
		_take.position = Vector3(_pole.position.x, float(_data.jetty) + 1.3, _pole.position.z - 0.05)
	else: # Standing in the bottom beside the boat.
		_pole.transform = Transform3D(Basis.from_euler(Vector3(0, 0, 0.12)), Vector3(1.35, float(_data.water) - 0.6, 121.0))
		_take.position = Vector3(1.2, float(_data.jetty) + 1.2, 121.0)


func _step_in() -> void:
	if state != MOORED:
		return
	state = STEPPING
	_strokes = 0
	_shook = way < 0.0
	_take.enabled = false
	_solid.disabled = true
	var who := player()
	who.frozen = true
	who.gravity = 0.0
	sound("b10_take", _take.position, -5.0)
	var tween := create_tween()
	var held := _pole.transform
	tween.tween_method(func(t: float) -> void: _pole.transform = held.interpolate_with(_pole_at(0.0), t), 0.0, 1.0, 1.9).set_trans(Tween.TRANS_SINE)
	await _carry(who, [Vector3(1.0 if way > 0.0 else 1.3, float(_data.jetty) + 0.03, aboard(Vector3(0, 0, STAND)).z), aboard(Vector3(0, DECK, STAND))], 0.0 if way < 0.0 else PI)
	sound("b10_board", aboard(Vector3.ZERO), -4.0)
	state = ROWING
	_rest = 0.0
	who.hint_changed.emit("[W]  Push")


## Moves the player along some places, looking where the boat goes.
func _carry(who: Player, places: Array, facing: float) -> void:
	var from := to_local(who.global_position)
	var turn := who.yaw
	var tilt := who.pitch
	for i: int in places.size():
		var to: Vector3 = places[i]
		var share := 1.0 / places.size()
		var steps := ceili(maxf(from.distance_to(to) / 1.7, 0.35) * Engine.physics_ticks_per_second)
		for step: int in steps:
			var t := smoothstep(0.0, 1.0, (step + 1.0) / steps)
			who.velocity = Vector3.ZERO
			who.global_position = to_global(from.lerp(to, t) + Vector3.UP * (0.16 * sin(t * PI) if i > 0 else 0.0))
			who.yaw = lerp_angle(turn, facing, (i + t) * share)
			who.pitch = lerpf(tilt, 0.02, (i + t) * share)
			await get_tree().physics_frame
			if not is_inside_tree():
				return
		from = to


func _physics_process(delta: float) -> void:
	_time += delta
	_was = _now
	match state:
		ROWING:
			_row(delta)
		AWAY:
			_speed = move_toward(_speed, 1.25, delta * 0.35)
			over = clampf(over - way * _speed * delta / (TO - FROM), 0.0, 1.0)
			if absf(over - 0.5) < 0.12:
				_boat.visible = false
				_pole.visible = false
	_now = over
	if state in [ROWING, STEPPING, LANDING]:
		return
	var at := player_at()
	# Out of the water, or out of the land.
	if (at.y < float(_data.water) - 0.5 and at.z > 50.0 and at.z < 126.0) or at.y < -9.0:
		player().place(to_global(SAFE[0 if at.z < HIDDEN else 1]), PI if at.z < HIDDEN else 0.0)
		sound("b10_stroke", at, -8.0, 0.8)
	if state == AWAY and not _boat.visible or state == MOORED and is_done():
		var side := 0.0 if at.z < HIDDEN else 1.0
		if over != side or state == AWAY:
			if side == 0.0 or Finale.is_done():
				_moor(side)
			elif _boat.visible:
				_boat.visible = false
				_pole.visible = false
				_take.enabled = false
				_solid.disabled = true


func _row(delta: float) -> void:
	if _stroke >= 0.0:
		var before := _stroke
		_stroke += delta
		var t := _stroke / STROKE
		if before / STROKE < 0.3 and t >= 0.3:
			sound("b10_stroke", aboard(Vector3(-0.8, 0, STAND)), -3.0, randf_range(0.92, 1.05))
		if t > 0.3 and t < 0.8:
			_speed += PUSH * delta / (STROKE * 0.5) * sin((t - 0.3) / 0.5 * PI) * PI / 2.0
		if t >= 1.0:
			_stroke = -1.0
			_rest = REST
	else:
		_rest -= delta
		if _rest <= 0.0 and (Input.is_action_pressed(&"forward") or Input.is_action_pressed(&"fire") or Input.is_action_pressed(&"interact")):
			_stroke = 0.0
			_strokes += 1
			if _strokes == 3:
				player().hint_changed.emit("")
			sound("b10_creak_%d" % (randi() % 3), aboard(Vector3.ZERO), -9.0, randf_range(0.9, 1.05))
	_speed *= exp(-DRAG * delta)
	var gone := over if way > 0.0 else 1.0 - over
	var left := (1.0 - gone) * (TO - FROM)
	var speed := _speed
	if left < 7.0: # The shore draws the boat in.
		speed = clampf(speed, 0.35, maxf(left * 0.5, 0.3))
	over = clampf(over + way * speed * delta / (TO - FROM), 0.0, 1.0)
	var who := player()
	who.velocity = Vector3.ZERO
	who.global_position = to_global(aboard(Vector3(0, DECK + _bob(STAND), STAND)))
	if gone > SHAKES_AT and not _shook:
		_quake()
	if left < 0.06:
		_land()


func _land() -> void:
	state = LANDING
	_stroke = -1.0
	var who := player()
	sound("b10_board", aboard(Vector3(0, 0, 3)), 0.0, 0.8)
	who.rumble = 0.0
	who.hint_changed.emit("")
	await get_tree().create_timer(0.7).timeout
	await _carry(who, [Vector3(1.0, float(_data.jetty) + 0.05, aboard(Vector3(0, 0, STAND)).z + way * 1.6), Vector3(0.0, float(_data.jetty) + 0.05, aboard(Vector3(0, 0, STAND)).z + way * 3.4)], PI if way > 0.0 else 0.0)
	who.gravity = Player.GRAVITY
	who.frozen = false
	_speed = 0.0
	_solid.disabled = true
	state = AWAY
	sound("b10_creak_1", aboard(Vector3.ZERO), -6.0, 0.85)
	finish()


## "All the dusk champaign trembled," and the land "fulminated a vermilion light".
func _quake() -> void:
	_shook = true
	sound("b10_quake", aboard(Vector3(0, 3, 6)), 2.0)
	_shaken = create_tween()
	_shaken.tween_property(self, ^"_shake", 1.0, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_shaken.tween_property(self, ^"_shake", 0.55, 0.9)
	_shaken.tween_property(self, ^"_shake", 0.85, 0.6)
	_shaken.tween_property(self, ^"_shake", 0.0, 3.2).set_trans(Tween.TRANS_SINE)


## How far a place along the boat rises and falls.
func _bob(at: float) -> float:
	return sin(_time * 0.9) * 0.022 + sin(_time * 1.37 + 1.0) * 0.012 - _pitching() * at


func _pitching() -> float:
	var t := _stroke / STROKE if _stroke > 0.0 else 0.0
	return 0.009 * sin(_time * 0.8 + 0.5) + 0.016 * sin(clampf((t - 0.3) / 0.6, 0.0, 1.0) * PI) + _shake * 0.02 * sin(_time * 11.0)


## The pole over one stroke: lifted and swung ahead, set on the bottom, and leaned on while the boat goes by.
func _pole_at(t: float) -> Transform3D:
	var reach := smoothstep(0.0, 0.26, t) * (1.0 - smoothstep(0.32, 0.8, t))
	var deep := smoothstep(0.2, 0.32, t) * (1.0 - smoothstep(0.8, 1.0, t))
	var lean := lerpf(0.12, -0.36, reach) + 0.42 * smoothstep(0.35, 0.8, t) * (1.0 - smoothstep(0.82, 1.0, t))
	var foot := Vector3(-0.72, -0.15 - 1.2 * deep, STAND + 0.55 + lerpf(0.1, 1.25, reach) - 1.0 * smoothstep(0.35, 0.8, t) * (1.0 - smoothstep(0.82, 1.0, t)))
	var turned := Basis(Vector3.UP, 0.0 if way > 0.0 else PI)
	return Transform3D(turned * Basis.from_euler(Vector3(lean, 0, 0.05)), Vector3(BERTH, float(_data.water), lerpf(FROM, TO, _seen())) + turned * foot)


## Where the boat is between two steps.
func _seen() -> float:
	return lerpf(_was, _now, Engine.get_physics_interpolation_fraction())


func _process(_delta: float) -> void:
	if _boat.visible:
		_boat.position = Vector3(BERTH, float(_data.water) + _bob(0.0), lerpf(FROM, TO, _seen()))
		var rock := 0.03 * sin(_time * 0.72) + 0.02 * sin(_time * 1.21) + _shake * 0.05 * sin(_time * 7.0)
		if _stroke > 0.0:
			rock += 0.035 * sin(_stroke / STROKE * PI)
		_boat.rotation = Vector3(-_pitching(), 0.0 if way > 0.0 else PI, rock)
		if state in [ROWING, LANDING, AWAY]:
			_pole.transform = _pole_at(maxf(_stroke, 0.0) / STROKE)
	var scene := B10Scene.of(self)
	if scene != null:
		var at := to_global(_boat.position)
		scene.river.set_shader_parameter(&"hull", 1.0 if _boat.visible else 0.0)
		scene.river.set_shader_parameter(&"boat", Vector4(at.x, at.z, _speed, clampf(_speed * 0.5, 0.0, 1.0) if _boat.visible else 0.0))
	if state == ROWING:
		player().rumble = _shake * 0.03
	_light(_eye())


# What is seen where. The castle is in sight from the great gate on, and the near shore until the
# boat is almost over.

func _find_lands() -> void:
	var ground := FinaleGround.of(self)
	for model: Node in ground.get_children():
		if String(model.name).begins_with("b10_"):
			if String(model.name) in ["b10_wood", "b10_shore"]:
				for piece: Node in model.find_children("part_*", "MeshInstance3D", true, false):
					_across.append(piece)
			if String(model.name) in ["b10_walls", "b10_outer"]:
				_behind.append(model)
			_lands[0 if String(model.name) in ["b10_wood", "b10_cliff", "b10_gate", "b10_shore"] else 2 if String(model.name) == "b10_keep" else 1].append(model)
	var root := FloorManager.containing(self).floor_root.get_node(^"Generated")
	for group: String in ["Rooms", "Walls", "Lights", "Reflections"]:
		for node: Node in root.get_node(group).get_children():
			if node is Node3D and not String(node.name).begins_with("Core"):
				_lands[2].append(node)
	for node: Node in root.get_node(^"Props").get_children():
		var prop := node as Node3D
		if prop == null or prop.position.z < HOUSE_NEAR or prop is FinaleGate:
			continue
		if _indoors(prop.position) > 0.0:
			_furniture.append(prop)
		else:
			_lands[2].append(prop)
	_behind.append_array(B10Scene.of(self).ghosts())
	_across.append_array(B10Scene.of(self).crowds())
	_lights_at = INF
	_light(_eye())


## From one side of the great gate, only what lies in line with its passage is drawn on the other.
func _look_through(eye: Vector3) -> void:
	var from := float(_data.gate)
	for piece: Node3D in _across:
		var seen := true
		var box := piece.global_transform * (piece as GeometryInstance3D).get_aabb()
		box.position -= global_position
		var beyond := box.end.z < from if eye.z > THROUGH else box.position.z > THROUGH and eye.z < from
		if beyond:
			var edge := from if eye.z > THROUGH else THROUGH
			var west := INF
			var east := -INF
			for z: float in [box.position.z, box.end.z]:
				var far := absf(z - eye.z) / absf(edge - eye.z)
				west = minf(west, eye.x + (-HALF - eye.x) * far)
				east = maxf(east, eye.x + (HALF - eye.x) * far)
			seen = box.end.x > west and box.position.x < east
		piece.visible = seen


func _eye() -> Vector3:
	return to_local(get_viewport().get_camera_3d().global_position)


func _light(at: Vector3) -> void:
	if absf(at.z - _lights_at) < 0.04 and _shake <= 0.0 and _lights_at != INF and absf(at.z - float(_data.house[1])) > 24.0:
		return
	var ground := FinaleGround.of(self)
	var scene := B10Scene.of(self)
	if ground == null or ground.air == null or scene == null:
		return
	var crossed := (at.z >= HIDDEN) != (_lights_at >= HIDDEN) or _lights_at == INF
	_lights_at = at.z
	if crossed:
		for node: Node3D in _lands[2]:
			node.visible = at.z >= HIDDEN
	var sides := Vector2i(int(at.z < LOST), int(at.z > IN_SIGHT))
	if sides != _sides:
		_sides = sides
		for side: int in 2:
			for node: Node3D in _lands[side]:
				node.visible = sides[side] == 1
		scene.show_side(sides.x == 1, sides.y == 1)
	_furnish(at)
	if at.z < HIDDEN:
		_look_through(at)
	else:
		for thing: Node3D in _behind:
			thing.visible = at.z < WITHIN or absf(at.x) < 5.0
	# The first light is the wood's, and from the great gate on the one over the castle. The second is the
	# near shore's until the boat is almost over.
	var beyond := at.z > 51.5
	var first: Dictionary = (ground.look.far if beyond else ground.look).key_a
	ground.move("key_a", Vector3(first.at[0], first.at[1], first.at[2]), first.reach)
	ground.shine("key_a", Color(String(first.color)), float(first.energy) * (smoothstep(51.5, 56.0, at.z) * lerpf(2.6, 1.0, smoothstep(104.0, 126.0, at.z)) if beyond else 1.0 - smoothstep(48.0, 51.5, at.z)))
	var over_there := at.z > 107.0
	var second: Dictionary = (ground.look.far if over_there else ground.look).key_b
	ground.move("key_b", Vector3(second.at[0], second.at[1], second.at[2]), second.reach)
	ground.shine("key_b", Color(String(second.color)), float(second.energy) * (smoothstep(107.0, 114.0, at.z) if over_there else 1.0 - smoothstep(98.0, 107.0, at.z)))
	var past := smoothstep(84.0, 108.0, at.z)
	var inside := _indoors(at)
	var there: Dictionary = ground.look.far
	var above := Color(String(ground.look.above[0])).lerp(Color(String(there.above[0])), past)
	var strong := lerpf(ground.look.above[1], there.above[1], past)
	ground.shine("above", above, strong)
	ground.shine("below", Color(String(ground.look.below[0])).lerp(Color(String(there.below[0])), past), lerpf(ground.look.below[1], there.below[1], past))
	var air := ground.air
	air.ambient_light_color = above.lerp(Color("#ffd9a8"), inside)
	air.ambient_light_energy = lerpf(strong * 0.7, 0.34, inside)
	# The fog is thickest on the river. In the house there is none.
	var river: Dictionary = ground.look.river
	var on_river := smoothstep(47.0, 57.0, at.z) * (1.0 - smoothstep(112.0, 132.0, at.z))
	# The mist closes in under the mouth of the hollow, and opens past it.
	var shut := smoothstep(70.0, 82.0, at.z) * (1.0 - smoothstep(88.5, 97.0, at.z))
	var fog: Dictionary = ground.look.fog if at.z < HIDDEN else there.fog
	var red := Color("#b5230c")
	var tone := Color(String(fog.color)).lerp(Color(String(river.color)), on_river).lerp(red, _shake * 0.8)
	var glow := lerpf(fog.energy, river.energy, on_river) * lerpf(1.0, 1.5, _shake)
	air.fog_light_color = tone
	air.fog_light_energy = glow
	air.fog_density = lerpf(lerpf(fog.density, river.density, on_river), river.shut, shut) * lerpf(1.0, 0.8, _shake) * (1.0 - inside * 0.9)
	air.background_color = tone
	air.background_energy_multiplier = glow
	if _shake > 0.0:
		ground.move("key_b", Vector3(-10, 12, at.z + 24.0), 70.0)
		ground.shine("key_b", red, 9.0 * _shake)
	var pale := Color(String(river.pale))
	var dawn := 1.0 - 0.62 * shut
	for paint: ShaderMaterial in [scene.river, scene.stream]:
		paint.set_shader_parameter(&"mirrored", tone)
		paint.set_shader_parameter(&"bright", glow * 0.8)
	var light := pale.srgb_to_linear() * (dawn * on_river)
	scene.river.set_shader_parameter(&"pale", Vector3(light.r, light.g, light.b))
	scene.river.set_shader_parameter(&"walls", Vector3(light.r, light.g, light.b) * 0.3)
	scene.river.set_shader_parameter(&"shore", to_global(Vector3(0, 0, (_data.walls as Array)[0])).z if on_river > 0.0 else 0.0)
	for i: int in scene.mist.size():
		var paint := scene.mist[i]
		paint.set_shader_parameter(&"color", tone.lerp(pale, 0.09 * i * (1.0 - _shake)))
		paint.set_shader_parameter(&"bright", lerpf(glow * 1.5, 0.62, i / 8.0))
		paint.set_shader_parameter(&"thick", lerpf(0.42, 0.62, shut))
	for i: int in scene.veils.size():
		scene.veils[i].set_shader_parameter(&"color", pale)
		scene.veils[i].set_shader_parameter(&"bright", 0.42 + 0.07 * i)
		scene.veils[i].set_shader_parameter(&"thick", 0.8 * (1.0 - smoothstep(112.0, 128.0, at.z)))
	var sky := scene.heaven
	sky.set_shader_parameter(&"high", Color("#060908").lerp(Color(0.75, 0.95, 0.8), smoothstep(100.0, 130.0, at.z)))
	sky.set_shader_parameter(&"low", (tone * minf(glow, 1.0)).lerp(Color(0.1, 0.16, 0.13), smoothstep(100.0, 130.0, at.z)))
	sky.set_shader_parameter(&"crossing", smoothstep(28.0, 34.0, at.z) * (1.0 - smoothstep(112.0, 138.0, at.z)))
	sky.set_shader_parameter(&"pale", pale.lerp(red, _shake * 0.55))
	sky.set_shader_parameter(&"dawn", dawn)
	sky.set_shader_parameter(&"haze", tone * glow)
	sky.set_shader_parameter(&"hazy", on_river * lerpf(0.25, 0.8, shut))


## From outside, only the furniture behind the nearest windows is drawn.
func _furnish(at: Vector3) -> void:
	var inside := _indoors(at) > 0.0
	var far := SEEN_WITHIN if inside else SEEN_IN
	for prop: Node3D in _furniture:
		prop.visible = prop.position.distance_squared_to(at) < far * far


## How far inside the castle's rooms somebody is, from 0 to 1.
func _indoors(at: Vector3) -> float:
	var x := at.x - float(_data.house[0])
	var z := at.z - float(_data.house[1])
	var deep := minf(minf(x + 8.6, 20.4 - x), minf(z + 15.4, 15.4 - z))
	return smoothstep(-0.6, 0.9, deep)


func _block(size: Vector3, at: Vector3) -> void:
	var solid := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	solid.shape = shape
	solid.position = at
	add_child(solid)
