class_name P80Pride
extends FinaleAct
## Humility, on the first terrace. The player takes a stone on the back, which bends the view down to the
## carvings under foot, and carries it past the stone people who carry theirs. At the end it fits an empty place in
## the wall. The back straightens, the sun comes up out of the sea, and gold runs along the wall of reliefs.
##
## The terrace is part of a circle: `on(s, out)` is a place on it, `s` meters along and `out` from the wall.
## The numbers are the same as in tools/finale/p80_plan.py.

const RELIEF := preload("res://game/props/finale/purgatorio/p80_relief.gdshader")
const FLOOR := preload("res://game/props/finale/purgatorio/p80_floor.gdshader")
const GLOW := preload("res://game/props/finale/purgatorio/purgatorio_glow.gdshader")
const SHADE := preload("res://game/props/finale/purgatorio/p80_shade.gdshader")
const FRIEZE := "res://art/models/finale_rock/p80_frieze.glb"
const PANELS := "res://art/models/finale_rock/p80_floor.glb"
const SEEN_BELOW: Array[String] = ["stone_0", "stone_1"] ## The parts of the wall of which something shows from the beach or from Peter's gate.
const PICTURE := "res://art/textures/finale_p80/%s.webp"
const MARBLE := "res://art/textures/hotel_marble_cream/color.jpg"
const HIGH := 12.0
const RADIUS := 95.0
const WALL := Vector2(-9.0, -9.5)
const LONG := 47.0
const EDGE := 5.7
const SOCKET := 45.3
const FITS_WITHIN := 1.75 ## Meters from the empty place. There the stone goes in by itself.
const STONES: Array[Vector3] = [Vector3(3.3, 3.0, 0.4), Vector3(1.9, 4.7, 1.9), Vector3(3.5, 4.6, 3.3), Vector3(4.6, 4.75, 5.0)] # s, out, turn.
const LIES: Array[Vector4] = [Vector4(0.711, -0.290, -0.641, 0.254), Vector4(0.321, -0.532, -0.783, 0.233), Vector4(-0.310, 0.950, 0.030, 0.220), Vector4(0.608, -0.778, -0.160, 0.230)] ## Which way the flat side looks that each one lies on, and how far that is from its middle.
const SUNK := 0.05 # Meters of it in the ground.
const BENT: Array[Vector3] = [Vector3(7.4, 5.1, 0.0), Vector3(11.7, 5.2, 0.2), Vector3(16.0, 5.05, -0.1), Vector3(20.6, 5.2, 0.1), Vector3(25.1, 5.1, 0.0), Vector3(29.4, 5.2, -0.15), Vector3(33.9, 5.05, 0.1), Vector3(38.2, 5.15, 0.0), Vector3(42.4, 5.1, 0.15)]
const BURDEN := 0.72 ## Walking speed under the stone, compared to without.
const DAWN := {"high": "#11276a", "middle": "#3d62b4", "low": "#a59cc4", "band": "#ff6c30", "band_bright": 2.1, "band_high": 0.075, "bright": 0.8, "sun_way": [0.77, -0.05, 0.64], "sun_color": "#ffc27a", "sun_bright": 0.0,
	"stars": 0.55, "four_stars": 1.0, "cirrus": 0.42, "heaps": 0.46, "heaps_high": 0.075, "cloud_light": "#ff9a7c", "cloud_shade": "#44467c", "water": "#0c2340"}
const DAY := {"high": "#2d5cae", "middle": "#7fa4d6", "low": "#ffb880", "band": "#ff9d4c", "band_bright": 1.1, "band_high": 0.15, "bright": 0.9, "sun_way": [0.752, 0.208, 0.631], "sun_color": "#ffdca8", "sun_bright": 1.0,
	"stars": 0.0, "four_stars": 0.0, "cirrus": 0.5, "heaps": 0.5, "heaps_high": 0.09, "cloud_light": "#ffd3a0", "cloud_shade": "#8f8db4", "water": "#0d3f5c"}
const LIGHTS := { ## Color and energy before dawn, and by day.
	"key_a": ["#ffb067", 0.0, "#ffbd78", 2.9], "key_b": ["#ffa58a", 0.52, "#ffc9a0", 0.35], "above": ["#6c8ad6", 0.62, "#9dbcf0", 0.62], "below": ["#8a7d9c", 0.26, "#cfa984", 0.42]}
const AIR := ["#8b86ad", 0.6, "#f0c8a0", 0.62]

var carrying := false
var is_set := false ## The stone is in its place.

var _held := -1 # Which stone.
var _stones: Array[MeshInstance3D] = []
var _shades: Array[MeshInstance3D] = [] # The dark at the foot of each.
var _takes: Array[Interactable] = []
var _solids: Array[CollisionShape3D] = []
var _burden: Node3D # On the camera.
var _rise: Tween # Of the stone, onto the back.
var _relief: Array[ShaderMaterial] = []
var _above: Array[MeshInstance3D] = [] # The parts of the wall that only show from the crack and the terrace.
var _floor: Array[ShaderMaterial] = []
var _place_glow: ShaderMaterial
var _place_lamp: OmniLight3D
var _lead := 0.0
var _was_up := false
var _breath := 0.0
var _over := 0.0 # Seconds beyond the edge.
var _day := 0.0


## A place on the terrace, seen from the floor's middle.
static func on(s: float, out: float, up := 0.0) -> Vector3:
	var a := s / RADIUS
	return Vector3(WALL.x - RADIUS + (RADIUS + out) * cos(a), HIGH + up, WALL.y - (RADIUS + out) * sin(a))


## The other way round: x is `s` and y is `out`.
static func along(at: Vector3) -> Vector2:
	var x := at.x - WALL.x + RADIUS
	var z := WALL.y - at.z
	return Vector2(atan2(z, x) * RADIUS, Vector2(x, z).length() - RADIUS)


## The turn of what stands with its back to the wall.
static func turn(s: float) -> float:
	return PI / 2.0 + s / RADIUS


func focus() -> Vector3:
	var gate := _gate()
	if gate != null and not gate.is_open:
		return gate.global_position + Vector3.UP * 1.2
	if carrying:
		return to_global(on(SOCKET, 0.4, 0.8))
	return _stones[0].global_position


func _gate() -> P80Gate:
	for node: Node in get_parent().get_children():
		if node is P80Gate:
			return node as P80Gate
	return null


func _build() -> void:
	_raise_frieze()
	_lay_floor()
	_lay_stones()
	_stand_bent()
	_open_place()
	_close_edges()
	set_hour(0.0)


func _show_done() -> void:
	is_set = true
	_stones[0].transform = _in_place(0)
	_shades[0].hide()
	_solids[0].disabled = true
	_takes[0].enabled = false
	_place_lamp.light_energy = 0.0
	_place_glow.set_shader_parameter(&"strength", 0.0)
	set_hour(1.0)
	_run_gold(200.0)


func _ready() -> void:
	super()
	set_hour(1.0 if is_done() else 0.0) # Again, once the shore has its star.


func _exit_tree() -> void:
	var one := player()
	if one != null:
		one.bow = 0.0
	if is_instance_valid(_burden):
		_burden.queue_free()


# ---- The hour

## The whole light of the level, from 0 before dawn to 1 when the sun stands over the sea.
func set_hour(day: float) -> void:
	_day = day
	var ground := FinaleGround.of(self)
	for which: String in LIGHTS:
		var light: Array = LIGHTS[which]
		ground.shine(which, Color(String(light[0])).lerp(Color(String(light[2])), day), lerpf(light[1], light[3], day))
	var above: Array = LIGHTS.above
	if ground.air != null:
		ground.air.ambient_light_color = Color(String(above[0])).lerp(Color(String(above[2])), day)
		ground.air.ambient_light_energy = lerpf(above[1], above[3], day)
		ground.air.fog_light_color = Color(String(AIR[0])).lerp(Color(String(AIR[2])), day)
		ground.air.fog_light_energy = lerpf(AIR[1], AIR[3], day)
	PurgatorioHeavens.of(self).blend(DAWN, DAY, day)
	var shore := P80Shore.of(self)
	if shore != null:
		shore.set_hour(day)


func _run_gold(to: float) -> void:
	for material: ShaderMaterial in _relief:
		material.set_shader_parameter(&"sun_to", to)


# ---- What is made

func _raise_frieze() -> void:
	var scene := (load(FRIEZE) as PackedScene).instantiate()
	var center := to_global(Vector3(WALL.x - RADIUS, HIGH, WALL.y))
	var kinds: Dictionary[String, ShaderMaterial] = {}
	for kind: String in ["stone", "gold", "stir", "back"]:
		var paint := ShaderMaterial.new()
		paint.shader = RELIEF
		FinaleFigures.carve(paint)
		paint.set_shader_parameter(&"grime", 0.25)
		paint.set_shader_parameter(&"marks", 0.45)
		paint.set_shader_parameter(&"pits", 0.35)
		paint.set_shader_parameter(&"marble", load(MARBLE))
		paint.set_shader_parameter(&"center", center)
		paint.set_shader_parameter(&"gilded", kind == "gold")
		paint.set_shader_parameter(&"stirs", kind == "stir")
		paint.set_shader_parameter(&"behind", kind == "back")
		if kind == "back":
			paint.set_shader_parameter(&"picture", load(PICTURE % "wall_light"))
		kinds[kind] = paint
		_relief.append(paint)
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var piece := part((node as MeshInstance3D).mesh, Vector3.ZERO)
		piece.visibility_range_end = 0.0
		piece.material_override = kinds[String(node.name).get_slice("_", 0)]
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if String(node.name) not in SEEN_BELOW:
			_above.append(piece)
	scene.free()
	for s: float in range(3, 46, 2):
		_block(Vector3(0.7, 4.0, 2.1), on(s, -0.2, 2.0), turn(s) - PI / 2.0)


## Whether an eye at a place is on the beach, the path or before the gate, where the edge of the terrace and the
## rock round the gate hide all of the wall but its south end. Rays from everywhere one can stand there have
## shown it. The first glimpses are from the sea 1.5 m farther east, in a jump, and from within the crack.
static func is_below(eye: Vector3) -> bool:
	return eye.z > 1.8 and eye.x < 10.0 and eye.y < HIGH - 0.7


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var shown := not is_below(to_local(camera.global_position))
	if _above[0].visible != shown:
		for piece: MeshInstance3D in _above:
			piece.visible = shown


func _lay_floor() -> void:
	var scene := (load(PANELS) as PackedScene).instantiate()
	for i: int in 8:
		var node := scene.get_node("panel_%d" % i) as MeshInstance3D
		var paint := ShaderMaterial.new()
		paint.shader = FLOOR
		paint.set_shader_parameter(&"marble", load(MARBLE))
		paint.set_shader_parameter(&"carved", load(PICTURE % ("floor_%d" % i)))
		paint.set_shader_parameter(&"lit", load(PICTURE % ("floor_%d_light" % i)))
		paint.set_shader_parameter(&"center", to_global(Vector3(WALL.x - RADIUS, HIGH, WALL.y)))
		_floor.append(paint)
		var panel := part(node.mesh, Vector3.UP * 0.01)
		panel.material_override = paint
		panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.free()


func _rock() -> ShaderMaterial:
	return P80Shore.rough(Color("#efe4d4"), 0.55)


func _lay_stones() -> void:
	var round_ := PlaneMesh.new()
	round_.size = Vector2.ONE * 1.3
	var dark := ShaderMaterial.new()
	dark.shader = SHADE
	for i: int in STONES.size():
		var stone := part(P80Shore.thing("stone_%d" % i), on(STONES[i].x, STONES[i].y, LIES[i].w - SUNK))
		stone.basis = Basis(Vector3.UP, STONES[i].z) * Basis(Quaternion(Vector3(LIES[i].x, LIES[i].y, LIES[i].z).normalized(), Vector3.DOWN))
		stone.visibility_range_end = 0.0
		stone.material_override = _rock()
		_stones.append(stone)
		var shade := part(round_, Vector3.ZERO)
		shade.material_override = dark
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shades.append(shade)
		_lay_shade(i)
		var solid := CollisionShape3D.new()
		var shape := SphereShape3D.new()
		shape.radius = 0.34
		solid.shape = shape
		solid.position = stone.position
		add_child(solid)
		_solids.append(solid)
		_takes.append(handle("Take the stone on your back", Vector3(1.0, 0.8, 1.0), stone.position, take.bind(i)))


## The carvings stand up a little over the ground.
func _lay_shade(which: int) -> void:
	var at := _stones[which].position
	var here := along(at)
	at.y = HIGH + (0.085 if here.x > 4.8 and here.x < 42.0 else 0.015)
	_shades[which].position = at
	_shades[which].set_instance_shader_parameter(&"dark", 1.0)
	_shades[which].show()


## Those who carry theirs, "as to sustain a ceiling or a roof".
func _stand_bent() -> void:
	var kinds: Array[String] = ["p80_bent_a", "p80_bent_b", "p80_bent_c"]
	var stone := P80Shore.rough(Color("#f2e9dc"), 0.9)
	stone.set_shader_parameter(&"rim", 0.12)
	for k: int in 3:
		var places: Array[Transform3D] = []
		for i: int in range(k, BENT.size(), 3):
			var at := on(BENT[i].x, BENT[i].y, -0.02)
			places.append(Transform3D(Basis(Vector3.UP, turn(BENT[i].x) + PI / 2.0 + BENT[i].z).scaled(Vector3.ONE * (1.02 + 0.03 * (i % 3))), at))
			var solid := CollisionShape3D.new()
			var shape := CapsuleShape3D.new()
			shape.radius = 0.42
			shape.height = 1.9
			solid.shape = shape
			solid.position = at + Vector3(0, 0.95, 0) + Basis(Vector3.UP, turn(BENT[i].x) + PI / 2.0) * Vector3(0, 0, 0.35)
			add_child(solid)
		var crowd := FinaleFigures.crowd(kinds[k], places, stone)
		add_child(crowd)


## The empty place in the wall, with a light in it.
func _open_place() -> void:
	var frame := part(P80Shore.thing("socket"), on(SOCKET, 0.02))
	frame.rotation.y = turn(SOCKET)
	frame.visibility_range_end = 0.0
	frame.material_override = FinaleFigures.stone(Color("#efe9df"), 0.6, 0.0, 0.2)
	_block(Vector3(0.5, 2.2, 2.0), on(SOCKET, -0.1, 1.1), turn(SOCKET) - PI / 2.0)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_place_glow = ShaderMaterial.new()
	_place_glow.shader = GLOW
	_place_glow.set_shader_parameter(&"core", 0.0)
	_place_glow.set_shader_parameter(&"strength", 0.35)
	var halo := part(quad, on(SOCKET, 0.2, 0.55))
	halo.scale = Vector3.ONE * 1.5
	halo.material_override = _place_glow
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_place_lamp = lamp(on(SOCKET, 0.9, 0.9), Color("#ffce8c"), 0.9, 4.5)


## Nobody falls off by mistake: a low wall that can't be seen.
func _close_edges() -> void:
	for s: float in range(1, 48, 2):
		_block(Vector3(0.2, 1.1, 2.15), on(s, EDGE, 0.55), turn(s) - PI / 2.0)


func _block(size: Vector3, at: Vector3, yaw: float) -> void:
	var solid := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	solid.shape = shape
	solid.position = at
	solid.rotation.y = yaw
	add_child(solid)


# ---- The stone

func take(who: Player, which: int) -> void:
	if carrying or is_set or who.frozen:
		return
	Hands.of(who).put_down() # It takes both arms, and Q sets down only one thing.
	carrying = true
	_held = which
	sound("finale_p80_lift", _stones[which].position, -2.0)
	_solids[which].disabled = true
	_allow_taking(false)
	var goal := to_local(who.global_position) + Vector3.UP * 1.55
	_rise = create_tween()
	_rise.tween_property(_stones[which], "position", goal, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_rise.parallel().tween_property(_shades[which], "instance_shader_parameters/dark", 0.0, 0.5)
	_rise.tween_callback(_load.bind(who))
	var down := create_tween()
	down.tween_property(who, "bow", 1.0, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	who.pace *= BURDEN
	say("[Q]  Set it down")


func _allow_taking(allowed: bool) -> void:
	for i: int in _takes.size():
		_takes[i].enabled = allowed
		_takes[i].position = _stones[i].position


## The stone's lower edge hangs into the view.
func _load(who: Player) -> void:
	if not carrying:
		return
	_stones[_held].hide()
	_shades[_held].hide()
	_burden = Node3D.new()
	who.camera.add_child(_burden)
	var stone := MeshInstance3D.new()
	stone.mesh = _stones[_held].mesh
	stone.material_override = _rock()
	stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(stone.material_override as ShaderMaterial).set_shader_parameter(&"seen", Vector2(0.1, 0.25))
	stone.position = Vector3(0.02, 0.59, -0.44)
	stone.rotation = Vector3(0.25, 0.4, 0.06)
	stone.scale = Vector3(1.35, 1.0, 1.0)
	_burden.add_child(stone)
	_burden.position.y = 0.5
	_burden.create_tween().tween_property(_burden, "position:y", 0.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _unhandled_input(event: InputEvent) -> void:
	if carrying and not player().frozen and event.is_action_pressed(&"extra"):
		put_down()
		get_viewport().set_input_as_handled()


## Letting go. It can be taken again.
func put_down() -> void:
	if not carrying:
		return
	_rise.kill() # Whoever lets go at once would leave it in the air.
	var here := along(player_at())
	var stone := _stones[_held]
	stone.position = on(clampf(here.x + 0.95, 1.0, SOCKET - 1.0), clampf(here.y, 0.9, 4.6), LIES[_held].w - SUNK)
	_free_back(1.4)
	stone.show()
	_lay_shade(_held)
	_solids[_held].position = stone.position
	_solids[_held].disabled = false
	sound("finale_p80_set", stone.position, -4.0)
	_held = -1
	_allow_taking(true)


func _free_back(seconds: float) -> void:
	carrying = false
	var who := player()
	who.pace /= BURDEN
	if is_instance_valid(_burden):
		_burden.queue_free()
	create_tween().tween_property(who, "bow", 0.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	who.hint_changed.emit("")


func _physics_process(delta: float) -> void:
	var who := player()
	var here := along(player_at())
	_watch_falls(who, here)
	_light_the_way(delta, here)
	if not carrying:
		return
	_breath -= delta
	if _breath <= 0.0:
		_breath = 2.7
		sound("finale_p80_breath_%d" % (randi() % 3), player_at() + Vector3.UP * 1.1, -15.0, randf_range(0.94, 1.04))
	if player_at().distance_to(on(SOCKET, 0.7)) < FITS_WITHIN:
		_set_in_place(who)


## The ground just ahead of whoever is bent grows clear.
func _light_the_way(delta: float, here: Vector2) -> void:
	_lead = move_toward(_lead, 1.0 if carrying else 0.0, delta * 0.7)
	var at := to_global(on(here.x + 1.7, clampf(here.y, 1.2, 4.2)))
	for paint: ShaderMaterial in _floor:
		paint.set_shader_parameter(&"lead", _lead)
		paint.set_shader_parameter(&"lead_at", at)


func _watch_falls(who: Player, here: Vector2) -> void:
	var at := player_at()
	if who.is_on_floor():
		_was_up = at.y > HIGH - 0.6 and here.x > 0.5 and here.y < 6.5
	# Whoever got over the edge and stands on a ledge there comes back, too.
	var is_over := here.x > 0.5 and here.x < LONG and here.y > EDGE + 0.35 and at.y > 2.0 and at.y < HIGH + 1.5
	_over = _over + get_physics_process_delta_time() if is_over else 0.0
	if _over > 1.2 or _was_up and not who.is_on_floor() and at.y < HIGH - 2.6 and here.y > EDGE - 0.6:
		who.place(to_global(on(clampf(here.x, 2.0, LONG - 1.0), 2.8, 0.1)))


## For the pictures: the player bent under the first stone, and the moment when the gold has come to `s`.
func show_carrying() -> void:
	player().frozen = false
	take(player(), 0)


func show_gold(s: float) -> void:
	if carrying:
		put_down()
	set_hour(0.62)
	_run_gold(s)


# ---- The end

func _in_place(which: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn(SOCKET) + 0.3 * which).scaled(Vector3.ONE * 1.02), on(SOCKET, 0.2, 0.54))


func _set_in_place(who: Player) -> void:
	is_set = true
	who.frozen = true
	var which := _held
	var stone := _stones[which]
	stone.global_position = who.camera.global_position + Vector3.UP * 0.45
	stone.show()
	_free_back(6.0)
	var goal := _in_place(which)
	var into := create_tween()
	into.tween_property(stone, "position", goal.origin + Basis(Vector3.UP, turn(SOCKET)) * Vector3(0, 0.12, 0.55), 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	into.parallel().tween_property(stone, "quaternion", goal.basis.get_rotation_quaternion(), 1.3)
	into.tween_callback(func() -> void: sound("finale_p80_set", goal.origin, 2.0))
	into.tween_property(stone, "position", goal.origin, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	into.parallel().tween_property(_place_glow, "shader_parameter/strength", 1.4, 0.7)
	into.tween_callback(_raise_sun.bind(who))
	into.tween_property(_place_glow, "shader_parameter/strength", 0.0, 3.0)
	into.parallel().tween_property(_place_lamp, "light_energy", 0.0, 3.0)


## The back straightens, and the eyes come up along the wall with the sun beside it.
func _raise_sun(who: Player) -> void:
	sound("finale_p80_sun", on(SOCKET - 6.0, 3.0, 2.0), 3.0)
	var from_yaw := who.yaw
	var to_yaw := from_yaw + wrapf(global_rotation.y + turn(SOCKET) + PI / 2.0 + 0.33 - from_yaw, -PI, PI)
	var from_pitch := who.pitch
	var turned := create_tween()
	turned.tween_method(func(t: float) -> void:
		who.yaw = lerpf(from_yaw, to_yaw, t)
		who.pitch = lerpf(from_pitch, deg_to_rad(5.0), t), 0.0, 1.0, 5.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var hour := create_tween()
	hour.tween_interval(1.2)
	hour.tween_method(set_hour, 0.0, 1.0, 9.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var gold := create_tween()
	gold.tween_interval(3.6)
	gold.tween_method(_run_gold, -2.0, 50.0, 5.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	gold.tween_callback(_run_gold.bind(200.0))
	await get_tree().create_timer(6.4).timeout
	if not is_instance_valid(who) or not is_inside_tree():
		return
	who.frozen = false
	finish()
	PurgatorioMark.release(who, Finale.marks())
