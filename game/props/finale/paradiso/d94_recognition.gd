class_name D94Recognition
extends FinaleAct
## The act of the Fixed Stars. The building floats at the rail, small enough to hold. Whoever
## reaches for it sees its windows light, one floor after another in the order they were visited.
## Each lights a star, and gold lines join them. The floor given up on 84 stays dark, and its star is
## missing.
##
## It goes on by itself once begun, faster while the player looks along it, and waits for a player who
## walks away.

const THREAD := preload("res://game/props/finale/paradiso/d94_thread.gdshader")
const TOWER := Vector3(0, 0.98, 8.72) ## Its street.
const RISE := 0.012 # How far it floats up and down.
const FIRST := 2.1 ## Seconds from one floor to the next, at first and at last.
const LAST_ONES := 0.38
const GAP := 1.5 # What the floor given up takes longer.
const EYES := 4.5 # Somebody who only stands and looks at it for so long begins as well.
const NEAR := 7.0
const FAR := 320.0 # How far away the new stars are.
const FLIGHT := 1.5 # Seconds that a window's light takes to get there.
const SPARKS := 10
const NAMES := 9
const GOLD := Color("#ffe0a0")

var tower: FinaleTower
var begun := false
var route: Array[String] = []
## How many floors of the route have had their turn.
var reached := 0

var _held: Node3D
var _use: Interactable
var _touch: FinaleSouls
var _wait := 0.6
var _ending := false
var _looking := 0.0
var _way := Vector3.FORWARD
var _speed := 0.0 # How fast the hand moves, smoothed.
var _stars: FinaleSouls
var _bright: Array[float] = []
var _threads: MultiMesh
var _paint := ShaderMaterial.new()
var _drawn: Array[Tween] = []
var _sparks: FinaleSouls
var _next_spark := 0
var _labels: Array[Label3D] = []
var _next_label := 0
var _reading: Label3D
var _read := ""
var _lamp: OmniLight3D
var _glow: FinaleSouls # The air round the tower.
var _time := 0.0
var _safe := Vector3(0, 0.05, 11.7)
var _lit := 0


func _build() -> void:
	_held = pivot(TOWER)
	tower = FinaleTower.new()
	_held.add_child(tower)
	_lamp = lamp(TOWER + Vector3(0, 0.6, 0.5), Color("#ffc27a"), 0.0, 6.0)
	_glow = FinaleSouls.one(TOWER + Vector3.UP * 0.55, Color("#ffae58"), 1.7)
	_glow.value(&"drift", 0.0)
	_glow.value(&"core", 0.0)
	_glow.value(&"rays", 0.12)
	_glow.value(&"ring", 0.0)
	_glow.value(&"energy", 0.0)
	add_child(_glow)
	route = FinaleTower.route()
	_use = handle("Reach for the building", Vector3(0.62, 2.0, 0.62), TOWER + Vector3.UP * 0.45, func(_player: Player) -> void: begin())
	_touch = FinaleSouls.one(TOWER, Color("#ffc070"), 0.13)
	_touch.value(&"drift", 0.0)
	_touch.value(&"core", 0.12)
	_touch.value(&"rays", 0.15)
	_touch.roam(TOWER, 2.0)
	_touch.value(&"shown", 0.0)
	add_child(_touch)
	_reading = _label()
	for i: int in NAMES:
		_labels.append(_label())
	_lay_out_stars()


func focus() -> Vector3:
	return to_global(TOWER + Vector3.UP * 0.5)


## The player reaches for it, and the first window lights.
func begin() -> void:
	if begun or is_done():
		return
	begun = true
	_use.enabled = false
	_wait = 0.7
	sound("d94_begin", TOWER, -6.0)


## How bright a floor's star is, from 0.
func star_light(id: String) -> float:
	return _bright[route.find(id)]


func _show_done() -> void:
	begun = true
	_use.enabled = false
	reached = route.size()
	tower.show_visited()
	for i: int in route.size():
		if route[i] != Finale.given_up():
			_shine(i, 1.0)
			_lit += 1
		_thread(i, 1.0)
	_warm(true)
	D94Heaven.of(self).answer(false)


func _physics_process(_delta: float) -> void:
	var someone := player()
	if someone == null:
		return
	var at := player_at()
	if someone.is_on_floor() and at.y > -0.2:
		var flat := Vector2(at.x, at.z)
		_safe = Vector3(flat.x, 0, flat.y).normalized() * 11.7 + Vector3.UP * 0.05
	elif at.y < -5.0 and not Finale.of(self).crossing:
		someone.place(to_global(_safe), atan2(_safe.x, _safe.z) + global_rotation.y, 0.0)


func _process(delta: float) -> void:
	_time += delta
	_held.position.y = TOWER.y + sin(_time * 0.7) * RISE
	_held.rotation.y = sin(_time * 0.23) * 0.16
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return
	var way := -eye.global_basis.z
	var near := to_local(eye.global_position).distance_to(TOWER) < NEAR
	var turned := way.angle_to(_way) / maxf(delta, 0.001)
	_way = way
	_speed = lerpf(_speed, minf(turned, 1.5), 1.0 - exp(-4.0 * delta))
	_move_touch(eye, way, near, delta)
	if is_done():
		_read_window(eye, way, near, delta)
		return
	if not begun:
		var at := tower.to_local(eye.global_position + way * eye.global_position.distance_to(focus()))
		_looking = _looking + delta if near and _far_from_street(eye) < 3.2 and Vector2(at.x, at.z).length() < 0.6 else 0.0
		if _looking > EYES:
			begin()
		return
	if _ending or not near:
		return
	_wait -= delta * lerpf(1.0, 1.7, clampf(_speed / 0.7, 0.0, 1.0))
	while _wait <= 0.0 and not _ending:
		if reached >= route.size():
			_end()
			return
		_wait += _step()


## The next floor of the route. Returns the seconds until the one after it.
func _step() -> float:
	var i := reached
	var id := route[i]
	reached += 1
	var gone := i / maxf(route.size() - 1.0, 1.0)
	var pause := LAST_ONES + (FIRST - LAST_ONES) * pow(1.0 - gone, 2.6)
	if id == Finale.given_up():
		_thread(i)
		return pause + GAP
	tower.light(id, 1.0, 0.35, 2.2)
	_lit += 1
	_warm()
	_say_name(id, i)
	var steps: Array[int] = [0, 2, 4, 7, 9]
	var tone := roundi(gone * 14.0)
	sound("d94_window", TOWER + Vector3.UP * tower.height_of(id), -9.0 - 3.0 * gone, pow(2.0, (steps[tone % 5] + 12.0 * floorf(tone / 5.0) - 12.0) / 12.0))
	_send(id, i)
	return pause


func _end() -> void:
	_ending = true
	await get_tree().create_timer(FLIGHT + 0.5).timeout
	sound("d94_answer", TOWER + Vector3.UP, -3.0)
	D94Heaven.of(self).answer()
	var pulse := create_tween()
	D94Heaven.fade(pulse, _paint, &"pulse", -0.1, 1.15, 4.5)
	pulse.tween_callback(func() -> void: _paint.set_shader_parameter(&"pulse", -1.0))
	var swell := create_tween()
	swell.tween_property(tower, "strength", 3.6, 1.6).set_trans(Tween.TRANS_SINE)
	swell.tween_property(tower, "strength", 2.2, 3.0).set_trans(Tween.TRANS_SINE)
	tower.material.set_shader_parameter(&"star", 3.0)
	await get_tree().create_timer(2.4).timeout
	finish()


## A small light on the tower where the player reaches.
func _move_touch(eye: Camera3D, way: Vector3, near: bool, delta: float) -> void:
	var from := to_local(eye.global_position)
	var along := global_basis.inverse() * way
	var out := Vector2(TOWER.x - from.x, TOWER.z - from.z)
	var flat := Vector2(along.x, along.z)
	var on := false
	if near and out.length() < 3.4 and flat.length() > 0.1 and out.dot(flat) > 0.0:
		var far := out.dot(flat) / flat.length_squared()
		var point := from + along * far
		var side := Vector2(point.x - TOWER.x, point.z - TOWER.z)
		on = side.length() < 0.42 and point.y > TOWER.y - 0.4 and point.y < TOWER.y + 1.5
		var back := -out.normalized() * 0.17
		point = Vector3(TOWER.x + side.x * 0.8 + back.x, clampf(point.y, TOWER.y - 0.25, TOWER.y + 1.35), TOWER.z + side.y * 0.8 + back.y)
		_touch.put(0, _touch.places[0].lerp(point, 1.0 - exp(-9.0 * delta)))
	D94Heaven.of(self).quiet = on
	var shown: float = _touch.material_override.get_shader_parameter(&"shown")
	_touch.value(&"shown", move_toward(shown, (0.55 if begun else 0.25) if on else 0.0, delta * 1.5))


## Afterward every window can be looked at for its name.
func _read_window(eye: Camera3D, way: Vector3, near: bool, delta: float) -> void:
	var id := tower.seen_from(eye.global_position, way) if near and _far_from_street(eye) < 3.4 else ""
	if id != "" and not tower.is_lit(id):
		id = ""
	if id != _read:
		_read = id
		if id != "":
			tower.light(id, 1.0, 0.2, 0.9)
			_reading.text = FinaleTower.name_of(id)
			_place_name(_reading, id, 1.0)
	_reading.modulate.a = move_toward(_reading.modulate.a, 1.0 if id != "" else 0.0, delta * (4.0 if id != "" else 1.6))
	_reading.outline_modulate.a = _reading.modulate.a * 0.85


func _far_from_street(eye: Camera3D) -> float:
	var from := to_local(eye.global_position)
	return Vector2(from.x - TOWER.x, from.z - TOWER.z).length()


func _label() -> Label3D:
	var label := words("", 0.056, TOWER, GOLD, "garamond")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.shaded = false
	label.modulate.a = 0.0
	label.outline_size = 16
	label.outline_modulate = Color(0.02, 0.03, 0.12, 0.0)
	label.render_priority = 6
	label.outline_render_priority = 5
	label.visibility_range_end = 9.0
	return label


func _say_name(id: String, i: int) -> void:
	var label := _labels[_next_label]
	_next_label = (_next_label + 1) % NAMES
	_place_name(label, id, 1.0 if i % 2 == 0 else -1.0)
	for other: Label3D in _labels: # A name that is in the way makes room.
		if other != label and other.modulate.a > 0.0 and other.horizontal_alignment == label.horizontal_alignment and absf(other.position.y - label.position.y) < 0.062:
			_fade_name(other, 0.0, 0.0, 0.22)
	label.text = FinaleTower.name_of(id)
	label.modulate.a = 0.0
	_fade_name(label, 0.3, 2.6 if i < 8 or route.size() - i < 8 else 1.6, 0.9)


## Brings a name up, leaves it there for `stay` seconds and lets it go. With 0 it only goes.
func _fade_name(label: Label3D, up: float, stay: float, down: float) -> void:
	if label.has_meta(&"tween"):
		(label.get_meta(&"tween") as Tween).kill()
	var tween := create_tween()
	label.set_meta(&"tween", tween)
	var show := func(to: float) -> void:
		label.modulate.a = to
		label.outline_modulate.a = to * 0.85
	var top := 1.0 if up > 0.0 else label.modulate.a
	if up > 0.0:
		tween.tween_method(show, 0.0, 1.0, up)
		tween.tween_interval(stay)
	tween.tween_method(show, top, 0.0, down)


## Beside the floor's windows, to the right or left of somebody who stands at the rail.
func _place_name(label: Label3D, id: String, side: float) -> void:
	var from := player_at()
	var away := Vector3(TOWER.x - from.x, 0, TOWER.z - from.z).normalized()
	var right := away.cross(Vector3.UP)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if side > 0.0 else HORIZONTAL_ALIGNMENT_RIGHT
	label.position = TOWER + Vector3.UP * tower.height_of(id) + right * side * 0.19 - away * 0.10


func _shine(i: int, bright: float) -> void:
	_bright[i] = bright
	_stars.tint(i, _star_color(route[i]), bright)


func _star_color(id: String) -> Color:
	return tower.color_of(id).lerp(Color("#ffc860"), 0.7)


## The route drawn as it was: from left to right in the order of the visits, and as high as the floor.
## So whoever went up and down a lot has a jagged one, and the lines never cross.
func _star_at(i: int, high: float) -> Vector3:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(route[i])
	var along := i / maxf(route.size() - 1.0, 1.0)
	var height := 11.0 + 27.0 * high + dice.randf_range(-1.4, 1.4)
	var compass := -57.0 + 47.0 * along + dice.randf_range(-0.35, 0.35)
	return D94Heaven.toward(compass, height) * FAR


func _lay_out_stars() -> void:
	var order: Array[String] = route.duplicate()
	order.sort_custom(func(one: String, other: String) -> bool: return tower.height_of(one) < tower.height_of(other))
	var places: Array[Vector3] = []
	for i: int in route.size():
		places.append(_star_at(i, order.find(route[i]) / maxf(order.size() - 1.0, 1.0)))
	var sky := D94Heaven.of(self).turning()
	_stars = FinaleSouls.crowd(places, GOLD, 3.4, 94)
	_stars.value(&"drift", 0.0)
	_stars.value(&"rays", 0.9)
	_stars.value(&"ring", 0.5)
	_stars.value(&"energy", 1.6)
	_stars.value(&"core", 0.45)
	for i: int in places.size():
		_bright.append(0.0)
		_shine(i, 0.0)
	sky.add_child(_stars)
	_paint.shader = THREAD
	_threads = MultiMesh.new()
	_threads.transform_format = MultiMesh.TRANSFORM_3D
	_threads.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 2)
	quad.center_offset = Vector3(0.5, 0, 0)
	_threads.mesh = quad
	_threads.instance_count = maxi(route.size() - 1, 0)
	for i: int in _threads.instance_count:
		var from := places[i]
		var to := places[i + 1]
		var x := to - from
		var y := x.cross(from).normalized()
		_threads.set_instance_transform(i, Transform3D(Basis(x, y, x.cross(y).normalized()), from))
		_threads.set_instance_custom_data(i, Color(0, 0, 1, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _threads
	node.material_override = _paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3.ONE * -FAR, Vector3.ONE * FAR * 2.0)
	sky.add_child(node)
	var sparks: Array[Vector3] = []
	for i: int in SPARKS:
		sparks.append(TOWER)
	_sparks = FinaleSouls.crowd(sparks, GOLD, 0.05, 7)
	_sparks.value(&"drift", 0.0)
	_sparks.value(&"least", 0.012)
	_sparks.roam(Vector3.ZERO, FAR * 1.5)
	for i: int in SPARKS:
		_sparks.tint(i, GOLD, 0.0)
	add_child(_sparks)


## A light goes from the window to its place in the sky, where a star answers.
func _send(id: String, i: int) -> void:
	var slot := _next_spark
	_next_spark = (_next_spark + 1) % SPARKS
	var from := TOWER + Vector3(0, tower.height_of(id), 0.12)
	var sky := D94Heaven.of(self).turning()
	var color := _star_color(id)
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		var there := sky.transform * _stars.places[i]
		# Up beside the tower first, and then away.
		var far := pow(t, 4.0)
		var near := from + Vector3(there.x, 0, 0).normalized() * 0.5 * t + Vector3.UP * 1.1 * t
		_sparks.put(slot, near.lerp(there, far), 0.05)
		_sparks.tint(slot, color, smoothstep(0.0, 0.15, t) * smoothstep(1.0, 0.92, t)), 0.0, 1.0, FLIGHT)
	tween.tween_callback(func() -> void: _thread(i))
	tween.tween_method(func(t: float) -> void:
		_shine(i, minf(t * 3.0, 1.0))
		_stars.put(i, _stars.places[i], 3.4 * (1.0 + 2.4 * exp(-t * 4.0) * smoothstep(0.0, 0.1, t))), 0.0, 1.0, 1.2)


## Draws the line that ends at a star of the route. Beside the missing one the lines stop short.
func _thread(i: int, at_once := 0.0) -> void:
	if i == 0:
		return
	var gone := Finale.given_up()
	var start := 0.62 if route[i - 1] == gone else 0.0
	var stop := 0.38 if route[i] == gone else 1.0
	var place := i / float(route.size())
	if at_once > 0.0:
		_threads.set_instance_custom_data(i - 1, Color(1.05, start, stop + 0.05 if stop >= 1.0 else stop, place))
		return
	create_tween().tween_method(func(t: float) -> void:
		_threads.set_instance_custom_data(i - 1, Color(t, start, stop + 0.05 if stop >= 1.0 else stop, place)), 0.0, 1.05, 0.9)


## The more windows are lit, the more light falls on the ring and the rail.
func _warm(at_once := false) -> void:
	var goal := _lit / maxf(route.size(), 1.0)
	var heaven := D94Heaven.of(self)
	var show := func(energy: float) -> void:
		_lamp.light_energy = energy * 0.8
		_glow.value(&"energy", energy * 0.42)
		heaven.lamp_at(TOWER + Vector3(0, 0.6, 0), Color("#ffbe72"), energy * 0.95)
	if at_once:
		show.call(goal)
	else:
		create_tween().tween_method(show, _lamp.light_energy / 0.8, goal, 0.5)
