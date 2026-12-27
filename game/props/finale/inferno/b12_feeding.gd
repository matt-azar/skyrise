class_name B12Feeding
extends FinaleAct
## The third circle. The hound lies across the way out. The player takes earth from the mud in both
## hands, as the Guide does who stands there in stone, and throws it into each of the three jaws. Each
## shuts, gnaws and sinks. After the third the beast lies down, and the way is over its back.

const HOUND_AT := Vector3(0, 0, -24) ## The same as in tools/finale/land/b12.py.
const GUIDE_AT := Vector3(-5.0, 0, -7.6)
const ICE: Array[Vector2] = [Vector2(-7.9, 7.4), Vector2(-5.6, 0.4), Vector2(-9.4, 9.9)] ## Hail too large to be hail.
const MELTS := 80.0 ## Seconds in the hand.
const START := Vector3(0, 0.4, 21.2)
const MUD := "res://art/models/finale_rock/b12_mud.glb"
const TAKES := Rect2(-12, -16, 24, 15) ## Where earth can be taken: before the hound.
const NEAR := 19.0 ## How far earth can be thrown into a mouth.
const AIM := 0.72 ## Radians a throw may miss a mouth by, and still go in.
const SPEED := 13.0
const LIGHT := Color("#d2c07c")
const LIT := 7.0
const FREED := 11.0 ## How bright it is once the hound no longer lies in the light.

var hound: B12Hound
var weather: B12Weather

var _earth: Interactable
var _guides: Interactable
var _flying: Array[Dictionary] = []
var _brighter := 0.0


func focus() -> Vector3:
	if hound.is_down():
		var gate := HOUND_AT + Vector3(1.4, 6.0, 0)
		return to_global(Vector3(0, 7.5, -47) if player_at().z < HOUND_AT.z + 1.0 else gate)
	if player_at().z > 3.0:
		return to_global(HOUND_AT + Vector3(0, 6, 7))
	if not Hands.has(self, "earth"):
		return to_global(GUIDE_AT + Vector3(0.2, 1.1, -0.5))
	for i: int in [1, 0, 2]:
		if hound.is_hungry(i):
			return hound.mouth(i)
	return to_global(HOUND_AT + Vector3(0, 2, 4))


func _build() -> void:
	B12Earth.prepare()
	weather = B12Weather.new()
	add_child(weather)
	weather.set_up()
	hound = B12Hound.new()
	hound.position = HOUND_AT
	add_child(hound)
	hound.set_up()
	hound.has_lain_down.connect(finish)
	hound.struck.connect(_struck)
	_stand_guide()
	_earth = _take_here()
	for i: int in ICE.size():
		_lay_ice(ICE[i])
	var rain := loop("loop_finale_b12_rain", Vector3(0, 5, 8), -4.0, 200.0)
	rain.unit_size = 30.0
	rain.play()
	var roof := loop("loop_aquarium_drips", Vector3(-6, 3, 0), -8.0, 40.0)
	roof.play()




func _show_done() -> void:
	hound.lie_at_once()
	_brighter = 1.0
	_light()


func _process(delta: float) -> void:
	var has := Hands.has(self, "earth")
	var near := player_at().distance_to(HOUND_AT + Vector3(0, 0, 9)) < NEAR + 3.0
	hound.tempted = move_toward(hound.tempted, 1.0 if has and near else 0.0, delta * 0.8)
	_earth.enabled = not has
	_guides.enabled = not has
	if hound._wants_down and _brighter < 1.0:
		_brighter = minf(1.0, _brighter + delta / 6.0)
		_light()
	weather.water.set_shader_parameter(&"dark", hound.bulk())


func _physics_process(delta: float) -> void:
	for flight: Dictionary in _flying.duplicate():
		_fly(flight, delta)
	if player_at().y < -4.0: # Out of the land, somehow.
		player().place(to_global(START))


func _unhandled_input(event: InputEvent) -> void:
	# The key that takes the earth throws it too.
	if event.is_action_pressed(&"interact") and Hands.has(self, "earth") and player().target == null and not player().frozen:
		throw_earth(player())


func take_earth(who: Player) -> void:
	if Hands.has(self, "earth"):
		return
	var earth := B12Earth.held()
	earth.on_use = throw_earth
	Hands.of(who).take(earth)
	sound("finale_b12_take", to_local(who.global_position), -4.0)


func throw_earth(who: Player) -> void:
	_throw(who, B12Earth.clod(0.13), true)


## Whatever is in the hands flies off. The hound only takes earth.
func _throw(who: Player, clod: Node3D, is_earth: bool) -> void:
	Hands.of(who).discard()
	var from := who.camera.global_position - who.camera.global_basis.z * 0.5 - Vector3.UP * 0.2
	var way := -who.camera.global_basis.z
	sound("finale_b12_throw", to_local(from), -6.0)
	add_child(clod)
	clod.global_position = from
	var into := _aimed_at(who.camera.global_position, way) if is_earth else -1
	var flight := {"clod": clod, "into": into, "time": 0.0, "from": from, "speed": way * SPEED + Vector3.UP * 2.5, "ice": not is_earth}
	if into >= 0:
		flight["takes"] = maxf(0.35, from.distance_to(hound.mouth(into)) / SPEED)
	_flying.append(flight)


## The hungry mouth that a throw goes toward, or -1.
func _aimed_at(from: Vector3, way: Vector3) -> int:
	var best := -1
	var least := AIM
	for i: int in 3:
		var to := hound.mouth(i) - from
		if not hound.is_hungry(i) or to.length() > NEAR or _flying.any(func(f: Dictionary) -> bool: return f.into == i):
			continue
		var off := way.angle_to(to)
		if off < least:
			least = off
			best = i
	return best


func _fly(flight: Dictionary, delta: float) -> void:
	var clod := flight.clod as Node3D
	flight.time += delta
	clod.rotate_x(delta * 7.0)
	if int(flight.into) >= 0:
		var t: float = flight.time / flight.takes
		var to := hound.mouth(flight.into)
		clod.global_position = (flight.from as Vector3).lerp(to, t) + Vector3.UP * sin(t * PI) * 0.09 * (flight.from as Vector3).distance_to(to)
		if t >= 1.0:
			_flying.erase(flight)
			clod.queue_free()
			hound.feed(flight.into)
			B12Earth.splash(self, to_local(to), 16, 2.6, 0.045)
			if hound.how_many_fed() == 3:
				get_tree().create_timer(B12Hound.GNAWS + B12Hound.SINKS + 0.7, false).timeout.connect(hound.lie_down)
		return
	var speed: Vector3 = flight.speed
	speed.y -= 11.0 * delta
	flight.speed = speed
	var next := clod.global_position + speed * delta
	var query := PhysicsRayQueryParameters3D.create(clod.global_position, next, 1, [player().get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() and flight.time < 6.0:
		clod.global_position = next
		return
	_flying.erase(flight)
	clod.queue_free()
	if not hit.is_empty():
		sound("finale_b12_ice" if flight.ice else "finale_b12_splat", to_local(hit.position), -4.0)
		if not flight.ice:
			B12Earth.splash(self, to_local(hit.position), 14, 2.2, 0.05)


## Mud leaps where a head or the trunk comes down, and the ground shakes.
func _struck(at: Vector3, weight: float) -> void:
	if weight < 1.0:
		B12Earth.splash(self, HOUND_AT + at + Vector3(0, -0.6, 1.2), 46, 4.6, 0.08)
	else:
		for x: float in [-6.4, -4.2, -1.4, 1.4, 4.2, 6.4]:
			B12Earth.splash(self, HOUND_AT + Vector3(x, 0.2, 9.8 - absf(x) * 0.6), 60, 7.0, 0.13)
	var who := player()
	who.rumble = 0.035 * weight * clampf(1.6 - player_at().distance_to(HOUND_AT + at) / 25.0, 0.2, 1.0)
	create_tween().tween_property(who, "rumble", 0.0, 0.5 + 1.1 * weight)


func _light() -> void:
	var share := smoothstep(0.0, 1.0, _brighter)
	FinaleGround.of(self).shine("key_a", LIGHT, lerpf(LIT, FREED, share))
	weather.glow(lerpf(1.0, 1.5, share))


## A hailstone as large as a fist, which melts in the hand and lies there again on another visit.
func _lay_ice(at: Vector2) -> void:
	var stone := _ice_ball(0.075)
	var place := Vector3(at.x, B12Field.of().height(at.x, at.y) + 0.05, at.y)
	stone.position = place
	add_child(stone)
	var pick := handle("Pick up the hailstone", Vector3.ONE * 0.26, place + Vector3.UP * 0.05, func(who: Player) -> void:
		stone.visible = false
		var ice := Held.new(&"hailstone", "Hailstone", Vector3.ONE * 0.13)
		ice.verb = "Throw"
		ice.own_throw = true
		ice.pose.origin = Vector3(0.16, -0.24, -0.45)
		var ball := _ice_ball(0.06)
		ball.position.y = 0.06
		ice.add_child(ball)
		ice.on_use = func(thrower: Player) -> void: _throw(thrower, _ice_ball(ball.scale.x), false)
		Hands.of(who).take(ice)
		sound("finale_b12_ice", place, -8.0)
		var melt := ice.create_tween()
		melt.tween_property(ball, "scale", Vector3.ONE * 0.012, MELTS)
		melt.tween_callback(func() -> void:
			if Hands.of(who).item == ice:
				Hands.of(who).discard()))
	pick.used.connect(func(_who: Player) -> void: pick.queue_free())


func _ice_ball(size: float) -> MeshInstance3D:
	var ball := B12Earth.clod(size)
	var ice := B12Weather.stone(Color("#b9b2a0"), -100.0, 0.0)
	ice.set_shader_parameter(&"rim", 0.5)
	ball.material_override = ice
	return ball


## All the mud before the hound can be taken.
func _take_here() -> Interactable:
	var land := (load(MUD) as PackedScene).instantiate()
	var faces := (land.get_node(^"solid") as MeshInstance3D).mesh.get_faces()
	land.free()
	var near := PackedVector3Array()
	for i: int in range(0, faces.size(), 3):
		if TAKES.has_point(Vector2(faces[i].x, faces[i].z)):
			for k: int in 3:
				near.append(faces[i + k] + Vector3.UP * 0.03)
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(near)
	var made := Interactable.new()
	made.prompt = "Take earth"
	var solid := CollisionShape3D.new()
	solid.shape = shape
	made.add_child(solid)
	add_child(made)
	made.used.connect(take_earth)
	return made


func _stand_guide() -> void:
	var marble := B12Weather.flesh(Color("#8f8676"), global_position.y, 0.9)
	marble.set_shader_parameter(&"seen", Vector2(0.5, 1.0))
	marble.set_shader_parameter(&"rim", 0.4)
	var guide := FinaleFigures.one("b12_guide", marble)
	guide.position = GUIDE_AT + Vector3.UP * (B12Field.of().height(GUIDE_AT.x, GUIDE_AT.z) - 0.05)
	guide.rotation.y = PI - 0.28
	guide.scale = Vector3.ONE * 1.12
	add_child(guide)
	var clod := B12Earth.clod(0.12)
	clod.position = Vector3(0, 1.38, 0.6)
	clod.scale = Vector3(0.15, 0.1, 0.12)
	guide.add_child(clod)
	_guides = handle("Take earth", Vector3(0.5, 0.45, 0.5), guide.position + Vector3(0, 1.5, 0) + Vector3(sin(guide.rotation.y), 0, cos(guide.rotation.y)) * 0.65, take_earth)
	var body := CollisionShape3D.new()
	var post := CylinderShape3D.new()
	post.radius = 0.42
	post.height = 2.0
	body.shape = post
	body.position = guide.position + Vector3.UP
	add_child(body)
