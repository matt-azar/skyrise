class_name MoonLander
extends Prop
## Katydid, the station's lander. Climb the ladder, and fly her from the left-hand window:
## up from where she stands, or down from 700 meters over the canyon. MoonLanderFlight does
## the flying and MoonLanderPanel the instruments. Her front is +Z, her origin under her feet.
##
## Nothing goes wrong for good. She bounces, picks her own feet, and settles upright. Esc in
## the air makes her land herself, and Esc again brings her home behind a blink. In flight the
## player's body waits at the home pad, so a game saved then goes on there.

enum State {STANDING, BOARDING, READY, FLYING, HOPPING, LEAVING, COMING_HOME}

const GROUP := &"moon_lander"
const HOME := "home_pad"
const PADS: Array[String] = ["home_pad", "far_pad", "rim_pad"]
const PAD_NAMES: Dictionary = {"home_pad": "the home pad", "far_pad": "the far pad", "rim_pad": "the rim pad"}
const PAD_SIZE := 9.0
const HOME_YAW := PI
const EYE := Vector3(0.55, 4.72, 0.52)
const PANEL := Vector3(0, 4.565, 1.318)
const WAIST := 3.0 # What she turns about.
const FEET := 3.28084
const STEEP := 0.970 # The least a slope's normal may point up: 14 degrees.
const CLIMB_SECONDS := 2.6
const START := Vector3(-18, 700, -600)
const START_SPEED := Vector3(0, -9, 21)
const GROUND_HINT := "[Space]  Lift off      [Q]  Begin a descent from 2,300 feet      [1] [2] [3]  Choose a pad      [Esc]  Climb down"
const FLY_HINT := "[W] [A] [S] [D]  Move      [Shift] [Ctrl]  Up and down      [Q] [E]  Turn      [F]  Hover assist      [Esc]  Set her down"
const AUTO_HINT := "The computer has her. Move the stick to take over.      [Esc]  Set her down"
const DOWN_HINT := "Setting herself down.      [W] [A] [S] [D]  Take her back      [Esc]  Straight home"
## The station's own landings, best first: name, feet a second, feet from the middle, percent left.
const CREW: Array = [["IVY", 0.4, 0, 71], ["LAMB", 1.1, 2, 58], ["BRANDYWINE", 2.0, 5, 55], ["SORRELL", 2.6, 11, 40], ["CALLOWAY", 2.4, 96, 49], ["ACHTERBERG", 6.1, 24, 33], ["POKORNY", 7.7, 9, 62]]
const HARD: Array[String] = ["Ed will want a word about the strut.", "That was a landing. Several, in fact.", "Everything in the lockers has moved one locker over.", "The seismograph enjoyed that."]

var state := State.STANDING
var flight := MoonLanderFlight.new()
var seat: MoonLanderSeat
var panel: MoonLanderPanel
## The pad the needle points to.
var pad := HOME
## This visitor's landings: {"speed", "off", "fuel", "marks", "pad"}, in feet.
var best: Dictionary = {}
var last: Dictionary = {}
var landings := 0
## Set by pictures, which want the moment to hold still.
var held := false

var _hull: Node3D
var _dish: Node3D
var _cabin: MeshInstance3D
var _lamp: OmniLight3D
var _eyes: Node3D
var _stick: Node3D
var _lift: Node3D
var _skin: ShaderMaterial
var _shadow: MeshInstance3D
var _dust: Array[MeshInstance3D] = []
var _jets: Array[MeshInstance3D] = []
var _voice: Voice
var _engine: AudioStreamPlayer
var _fans: AudioStreamPlayer
var _time := 0.0
var _seconds := 0.0
var _press := 0.0 # How far the legs are pushed in, and how fast.
var _press_speed := 0.0
var _rung := 0
var _descending := false
var _setting_down := false
var _seen_above := 9999.0
var _contact := false
var _alarm := 0.0
var _alarmed := false
var _warned: Dictionary[StringName, bool] = {}
var _sunlit := 1.0
var _look_sun := 0.0
var _clock := 0.0
var _touch := 0.0 # Speed at the first touch
var _by_computer := false
var _hop_from := Transform3D.IDENTITY
var _hop_to := Transform3D.IDENTITY
var _hop_long := 1.0
var _hop_high := 0.5
var _is_fading := false


func _ready() -> void:
	add_to_group(GROUP)
	process_priority = -2 # Before the seat and the player's camera.
	_build()
	seat = MoonLanderSeat.on_ladder(self, _eyes)
	seat.set_meta(&"inside", true)
	seat.began.connect(_board)
	seat.finished.connect(_let_go)
	seat.wants_out.connect(_leave)
	seat.pressed.connect(_on_key)
	_make_solid()
	MoonBase.outdoors(self)
	for node: Node in _cabin.find_children("*", "GeometryInstance3D", true, false) + [_cabin]:
		(node as GeometryInstance3D).layers = 1 # Not the sun's.
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	remember()
	set_process(false)
	_show_inside(false)
	FloorManager.when_complete(func() -> void:
		if state == State.STANDING:
			stand_at(MoonGround.place(HOME) if flight.at == Vector3.ZERO else flight.at, flight.yaw if flight.at != Vector3.ZERO else HOME_YAW))


# Building ----------------------------------------------------------------------------------


func _build() -> void:
	_skin = skin()
	_hull = pivot(Vector3.ZERO)
	var scene := (load("res://art/models/moon_lander/katydid.glb") as PackedScene).instantiate()
	var mesh_of := func(id: String) -> Mesh: return (scene.find_child(id) as MeshInstance3D).mesh
	part(mesh_of.call("Hull"), Vector3.ZERO, _hull).material_override = _skin
	part(mesh_of.call("Feet"), Vector3.ZERO).material_override = _skin
	_dish = pivot(Vector3(-1.38, 5.66, 0.12), _hull)
	part(mesh_of.call("Dish"), Vector3.ZERO, _dish).material_override = _skin
	_cabin = part(mesh_of.call("Cabin"), Vector3.ZERO, _hull)
	var inside := ShaderMaterial.new()
	inside.shader = load("res://game/props/moon/lander_cabin.gdshader")
	_cabin.material_override = inside
	_cabin.visibility_range_end = 40.0
	scene.free()
	for i: int in 4: # On the quarters of the descent stage, below the lockers
		var sign_at := pivot(Vector3(0, 1.66, 0), _hull)
		sign_at.rotation.y = TAU * (i + 0.5) / 4.0
		var label := words("KATYDID", 0.2, Vector3(0, 0, 2.215), Color("f2f4ee"), "sign", sign_at)
		label.shaded = true
		label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	_eyes = pivot(EYE, _hull)
	_eyes.rotation.y = PI
	# The hand controllers
	_lift = pivot(Vector3(0.95, 4.0, 0.52), _cabin)
	cylinder(0.012, 0.10, Vector3(0, 0.05, 0), "#aab0b2 r0.4 m0.6", _lift)
	rounded(Vector3(0.10, 0.035, 0.035), 0.012, Vector3(0, 0.11, 0), "#d2571e r0.5", _lift)
	_stick = pivot(Vector3(0.18, 4.0, 0.72), _cabin)
	cylinder(0.011, 0.05, Vector3(0, 0.025, 0), "#aab0b2 r0.4 m0.6", _stick)
	rounded(Vector3(0.036, 0.11, 0.042), 0.015, Vector3(0, 0.10, 0), "#17191a r0.6", _stick)
	panel = MoonLanderPanel.new()
	panel.position = PANEL
	panel.rotation.y = PI
	_cabin.add_child(panel)
	panel.build()
	_build_grid()
	_lamp = lamp(Vector3(0.1, 5.15, 0.35), Color("ffe2b8"), 0.55, 3.0, _cabin)
	_lamp.light_cull_mask = 1
	_lamp.distance_fade_enabled = false
	_build_outside_effects()
	_voice = Voice.add_to(_eyes, Vector3(0.3, -0.2, -0.6), 3.0)
	_voice.earshot = 1.0e6
	_engine = _player_of("loop_moon_lander_engine")
	_fans = _player_of("loop_moon_lander_fans")


## The look of what stands outside. The pads use it too.
static func skin() -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load("res://game/props/moon/lander_hull.gdshader")
	made.set_shader_parameter(&"crinkle", load("res://art/textures/moon_lander/crinkle.png"))
	made.set_shader_parameter(&"sun_at", MoonBase.SUN_AT)
	return made


## Lines on the glass. Seen from the pilot's place, the one with the computer's number on it
## lies over the spot she is falling toward.
func _build_grid() -> void:
	var a := Vector3(0.30, 5.28, 1.42) # The window, as in tools/assets/moon_lander.py
	var b := Vector3(1.23, 4.82, 0.76)
	var c := Vector3(0.46, 3.90, 1.08)
	var glass := Plane(a, b, c)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var on_glass := func(right: float, down: float) -> Vector3:
		var way := Vector3(-sin(right) * cos(down), -sin(down), cos(right) * cos(down))
		return EYE + (glass.intersects_ray(EYE, way) as Vector3 - EYE) * 0.985
	var line := func(from: Vector2, to: Vector2, wide: float) -> void:
		var p: Vector3 = on_glass.call(from.x, from.y)
		var q: Vector3 = on_glass.call(to.x, to.y)
		var side := (q - p).cross(p - EYE).normalized() * wide
		for v: Vector3 in [p - side, q - side, q + side, p - side, q + side, p + side]:
			tool.add_vertex(v)
	line.call(Vector2(0, deg_to_rad(-4)), Vector2(0, deg_to_rad(46)), 0.0007)
	for i: int in 24:
		var down := deg_to_rad(i * 2.0)
		var half := deg_to_rad(3.4 if i % 5 == 0 else 1.2)
		line.call(Vector2(-half, down), Vector2(half, down), 0.0007)
		if i % 5 == 0:
			var number := words(str(i * 2), 0.018, on_glass.call(deg_to_rad(4.9), down), Color(0.93, 0.95, 0.9, 0.75), "sign", _cabin)
			number.basis = Basis.looking_at(number.position - EYE)
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.albedo_color = Color(0.93, 0.95, 0.9, 0.6)
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(look)
	part(tool.commit(), Vector3.ZERO, _cabin)


func _build_outside_effects() -> void:
	var shade := PlaneMesh.new()
	shade.size = Vector2(18, 76)
	shade.subdivide_width = 8
	shade.subdivide_depth = 40
	_shadow = _loose(shade, "lander_shadow")
	(_shadow.material_override as ShaderMaterial).set_shader_parameter(&"sun_at", MoonBase.SUN_AT)
	var disc := _disc()
	for i: int in 3:
		var sheet := _loose(disc, "lander_dust")
		(sheet.material_override as ShaderMaterial).set_shader_parameter(&"streaks", load("res://art/textures/moon_lander/streaks.png"))
		sheet.set_instance_shader_parameter(&"layer", float(i))
		(sheet.material_override as ShaderMaterial).render_priority = i
		_dust.append(sheet)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.42
	cone.bottom_radius = 0.05
	cone.height = 1.1
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 14
	for x: float in [-1.0, 1.0]:
		for z: float in [0.42, -1.45]:
			for way: float in [-1.0, 1.0]: # Up or down at each corner
				var jet := part(cone, Vector3(x * 1.72, 4.55 + way * 0.8, z), _hull)
				if way < 0.0:
					jet.rotation.x = PI
				var look := ShaderMaterial.new()
				look.shader = load("res://game/props/moon/lander_jet.gdshader")
				jet.material_override = look
				jet.hide()
				jet.set_meta(&"push", Vector2(signf(z) * way, -x * way)) # Which lean it brings about
				_jets.append(jet)


func _loose(mesh: Mesh, shader: String) -> MeshInstance3D:
	var made := part(mesh, Vector3.ZERO)
	made.top_level = true
	made.visibility_range_end = 0.0
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/moon/%s.gdshader" % shader)
	made.material_override = look
	made.custom_aabb = AABB(Vector3(-45, -40, -45), Vector3(90, 80, 90))
	made.hide()
	return made


static func _disc() -> Mesh:
	var points := PackedVector3Array()
	var order := PackedInt32Array()
	for r: int in 10:
		for s: int in 32:
			var far := pow((r + 0.3) / 9.3, 1.4)
			points.append(Vector3(sin(TAU * s / 32.0) * far, 0, cos(TAU * s / 32.0) * far))
	for r: int in 9:
		for s: int in 32:
			var next := (s + 1) % 32
			order.append_array([r * 32 + s, r * 32 + next, r * 32 + 32 + s, r * 32 + next, r * 32 + 32 + next, r * 32 + 32 + s])
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = points
	surface[Mesh.ARRAY_INDEX] = order
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	return made


func _player_of(id: String) -> AudioStreamPlayer:
	var made := AudioStreamPlayer.new()
	made.stream = Sounds.stream(id)
	made.volume_db = -60.0
	add_child(made)
	return made


## Felt through the hull, whatever the air is doing.
func _hear(id: String, volume_db := 0.0, pitch := 1.0) -> void:
	var made := AudioStreamPlayer.new()
	made.stream = Sounds.stream("moon_lander_" + id)
	made.volume_db = volume_db
	made.pitch_scale = pitch
	made.finished.connect(made.queue_free)
	add_child(made)
	made.play()


func _make_solid() -> void:
	var stage := CollisionShape3D.new()
	stage.name = "Stage"
	var drum := CylinderShape3D.new()
	drum.radius = 2.0
	drum.height = 1.55
	stage.shape = drum
	stage.position.y = 2.13
	add_child(stage)
	Blocks.add_shape(self, "Ascent", Vector3(2.6, 2.6, 2.6), Vector3(0, 4.2, -0.3))
	Blocks.add_shape(self, "Bell", Vector3(1.0, 1.0, 1.0), Vector3(0, 0.95, 0))
	for i: int in 4:
		var turned := Basis(Vector3.UP, TAU * i / 4.0)
		var strut := CollisionShape3D.new()
		strut.name = "Leg%d" % i
		var bar := CapsuleShape3D.new()
		bar.radius = 0.13
		bar.height = 2.7
		strut.shape = bar
		strut.transform = Transform3D(turned * Basis(Vector3.RIGHT, -0.56), turned * Vector3(0, 1.4, 2.7))
		add_child(strut)
		var foot := CollisionShape3D.new()
		foot.name = "Foot%d" % i
		var plate := CylinderShape3D.new()
		plate.radius = 0.44
		plate.height = 0.16
		foot.shape = plate
		foot.position = turned * Vector3(0, 0.08, 3.42)
		add_child(foot)


# Where she stands -----------------------------------------------------------------------------


## The pad she would be on at a point, or "".
static func pad_at(where: Vector3) -> String:
	for id: String in PADS:
		var off := MoonGround.place(id) - where
		if Vector2(off.x, off.z).length() < PAD_SIZE:
			return id
	return ""


func is_home() -> bool:
	return state != State.COMING_HOME and pad_at(global_position) == HOME


## How she rests at a point: on all four feet, and never far from upright.
func resting(where: Vector3, facing: float) -> Transform3D:
	var turned := Basis(Vector3.UP, facing)
	var under: Array[float] = []
	for i: int in 4:
		under.append(MoonGround.height(where + turned * (Basis(Vector3.UP, TAU * i / 4.0) * Vector3(0, 0, MoonLanderFlight.FEET))))
	var reach := MoonLanderFlight.FEET * 2.0
	var lean := Vector2((under[2] - under[0]) / reach, (under[1] - under[3]) / reach).limit_length(0.2)
	var tilted := turned * Basis(Vector3.RIGHT, lean.x) * Basis(Vector3.BACK, lean.y)
	return Transform3D(tilted, Vector3(where.x, (under[0] + under[1] + under[2] + under[3]) / 4.0, where.z))


func is_free(where: Vector3) -> bool:
	var off := where - MoonBase.middle
	var far := Vector2(off.x, off.z).length()
	if far < MoonLanderFlight.BASE_REACH + 3.0 or far > MoonLanderFlight.LAND_REACH + 8.0:
		return false
	if MoonGround.normal(where, 3.4).y < STEEP:
		return false
	var query := PhysicsShapeQueryParameters3D.new()
	var drum := CylinderShape3D.new()
	drum.radius = 3.9
	drum.height = 5.0
	query.shape = drum
	query.collision_mask = 1
	query.transform.origin = Vector3(where.x, MoonGround.height(where) + 3.0, where.z)
	query.exclude = [get_rid()]
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, 16):
		var thing := hit.collider as Node
		if thing != null and thing.name != &"Ground" and not thing is Player:
			return false
	return true


## The nearest place with room for her feet.
func free_spot(near: Vector3) -> Vector3:
	for ring: int in 26:
		for i: int in maxi(ring * 5, 1):
			var turned := TAU * i / maxf(ring * 5, 1.0)
			var spot := near + Vector3(sin(turned), 0, cos(turned)) * ring * 2.0
			if is_free(spot):
				spot.y = MoonGround.height(spot)
				return spot
	return MoonGround.place(HOME)


## Puts her on her feet somewhere, at once.
func stand_at(where: Vector3, facing: float) -> void:
	flight.at = where
	flight.yaw = facing
	flight.speed = Vector3.ZERO
	flight.lean = Vector2.ZERO
	flight.engine = false
	flight.throttle = 0.0
	flight.guided = false
	global_transform = resting(where, facing)
	flight.at = global_position
	state = State.STANDING
	collision_layer = 1
	_point_dish()
	for sheet: MeshInstance3D in _dust:
		sheet.hide()
	for jet: MeshInstance3D in _jets:
		jet.hide()
	_shadow.hide()
	_sunlit = _sun_at(global_position)
	_skin.set_shader_parameter(&"sunlit", _sunlit)


func _point_dish() -> void:
	_dish.global_basis = Basis.looking_at(-MoonBase.EARTH_AT)


## Where a person stands at the foot of the ladder.
func ladder_foot() -> Transform3D:
	var ahead := Basis(Vector3.UP, flight.yaw)
	var spot := global_position + ahead * Vector3(0, 0, 4.55)
	spot.y = MoonGround.height(spot) + 0.03
	return Transform3D(ahead, spot)


# Getting in and out ---------------------------------------------------------------------------


func _board() -> void:
	seat.hint = ""
	state = State.BOARDING
	_time = 0.0
	_rung = 0
	_is_fading = false
	_show_inside(true)
	_write_log()
	pad = pad_at(global_position) if not pad_at(global_position).is_empty() else pad
	if pad == HOME and is_home():
		pad = "far_pad"
	_eyes.transform = _on_ladder(0.0)
	seat.face(Vector2.ZERO)
	set_process(true)
	MoonBase.enter(self, "lander")


func _on_ladder(along: float) -> Transform3D:
	var at := Vector3(0, 1.7, 4.3).lerp(Vector3(0, 4.45, 2.95), along)
	at.x = sin(along * 26.0) * 0.03
	return Transform3D(Basis.looking_at(Vector3(0, -0.12, -1.0)), at)


## Straight to the window, with everything ready.
func take_place() -> void:
	state = State.READY
	_eyes.transform = Transform3D(Basis(Vector3.UP, PI), EYE)
	seat.face(Vector2(-0.22, -0.2))
	seat.hint = GROUND_HINT
	flight.fuel = 100.0
	flight.reserve = MoonLanderFlight.RESERVE
	_contact = true
	_seconds = 0.0
	if seat.player != null:
		seat.say_hint(GROUND_HINT)
	_fans.play()
	_fans.volume_db = -26.0
	panel.refresh(flight, _about(), -1.0)


func _leave() -> void:
	match state:
		State.BOARDING:
			_let_down()
		State.READY:
			_go_down()
		State.FLYING:
			if _setting_down:
				_fade(_go_home)
			else:
				_set_down()


func _go_down() -> void:
	state = State.LEAVING
	_time = 0.0
	_hear("hatch", -8.0)
	_fade(func() -> void:
		_fans.stop()
		_eyes.transform = _on_ladder(1.0)
		seat.face(Vector2.ZERO)
		_time = 100.0)


func _let_down() -> void:
	var who := seat.player
	if who != null:
		var foot := ladder_foot()
		who.place(foot.origin, foot.basis.get_euler().y, -0.05)
	seat.let_go()


## However it ended: also when the floor goes away with the player still inside.
func _let_go() -> void:
	set_process(false)
	_show_inside(false)
	_engine.stop()
	_fans.stop()
	if state in [State.FLYING, State.HOPPING]:
		if is_inside_tree():
			stand_at(MoonGround.place(HOME), HOME_YAW)
	state = State.STANDING


func _show_inside(on: bool) -> void:
	panel.visible = on
	_lamp.visible = on


func _fade(action: Callable, dark := 0.35) -> void:
	if _is_fading:
		return
	_is_fading = true
	MoonLanderFade.through(self, func() -> void:
		if not is_instance_valid(self) or not is_inside_tree():
			return
		_is_fading = false
		if seat.player != null:
			action.call(), dark)


# Keys -----------------------------------------------------------------------------------------


func _on_key(event: InputEvent) -> void:
	if event.is_echo() or not event.is_pressed() or _is_fading:
		return
	var which := Captions.picked(event)
	if which >= 0 and which < PADS.size() and state in [State.READY, State.FLYING]:
		_choose(which)
		return
	match state:
		State.BOARDING:
			if _time > 0.3:
				_time = CLIMB_SECONDS
		State.READY:
			if event.is_action_pressed(&"extra"):
				_fade(begin_descent, 0.5)
			elif event.is_action_pressed(&"fire") or event.is_action_pressed(&"hop") or event.is_action_pressed(&"sprint"):
				lift_off()
		State.FLYING:
			if event.is_action_pressed(Hands.USE):
				_toggle_assist()


func _choose(which: int) -> void:
	pad = PADS[which]
	_hear("switch", -10.0)
	Captions.say(self, "The needle points to %s." % PAD_NAMES[pad])


func _toggle_assist() -> void:
	flight.assist = not flight.assist
	flight.climb = flight.speed.y
	flight.guided = false
	_setting_down = false
	_hear("switch", -8.0)
	seat.say_hint(FLY_HINT)
	Captions.say(self, "Hover assist on. Let go and she stands still." if flight.assist else "By hand. She stays as you put her, and the throttle too.")


func _read_stick() -> void:
	var using := seat.player != null
	flight.stick = Vector2(seat.stick().x, -seat.stick().y)
	flight.lift = 0.0
	flight.turn = 0.0
	if not using:
		return
	flight.lift = clampf(maxf(Input.get_action_strength(&"sprint"), Input.get_action_strength(&"hop")) - Input.get_action_strength(&"crouch")
			+ Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) - Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT), -1.0, 1.0)
	var clicking := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) # The same action as E, but not meant.
	flight.turn = float(Input.is_action_pressed(&"interact") and not clicking) - float(Input.is_action_pressed(&"extra"))
	if flight.guided and not _is_fading and (flight.stick.length() > 0.3 or absf(flight.lift) > 0.3 and not _setting_down):
		_take_over()


func _take_over() -> void:
	flight.guided = false
	flight.climb = flight.speed.y
	_by_computer = false
	seat.say_hint(FLY_HINT)
	if _setting_down:
		_setting_down = false
	else:
		_say("yours")


# Flying ----------------------------------------------------------------------------------------


func lift_off() -> void:
	var from := pad_at(global_position)
	_take_off()
	flight.climb = 3.0
	flight.fuel = maxf(flight.fuel, 60.0)
	flight.reserve = MoonLanderFlight.RESERVE
	_hear("ignition", 0.0)
	seat.say_hint(FLY_HINT)
	var base := MoonBase.of(self)
	if base != null:
		base.tell(&"launched", {"pad": from})
		base.tell(&"thump", {"at": global_position, "size": 0.5})


func _take_off() -> void:
	state = State.FLYING
	collision_layer = 0
	flight.light_up()
	flight.lean = Vector2.ZERO
	_descending = false
	_setting_down = false
	_by_computer = false
	_seconds = 0.0
	_seen_above = 9999.0
	_contact = false
	_alarm = 0.0
	_alarmed = false
	_warned.clear()
	_touch = 0.0
	_engine.play()
	if seat.player != null: # The body waits at home, wherever she goes.
		var foot := MoonGround.place(HOME) + Basis(Vector3.UP, HOME_YAW) * Vector3(0, 0, 4.55)
		foot.y = MoonGround.height(foot) + 0.03
		seat.player.place(foot)


## 700 meters up and 600 out, over the canyon, with the computer flying until the stick moves.
func begin_descent() -> void:
	_take_off()
	flight.fuel = 100.0
	flight.reserve = MoonLanderFlight.RESERVE
	flight.at = MoonBase.middle + START
	flight.speed = START_SPEED
	flight.yaw = atan2(MoonGround.place(HOME).x - flight.at.x, MoonGround.place(HOME).z - flight.at.z)
	flight.lean = Vector2(-0.2, 0)
	flight.assist = true
	flight.guided = true
	var home := MoonGround.place(HOME)
	var way := (flight.at - home) * Vector3(1, 0, 1)
	flight.goal = home + way.normalized() * 48.0
	flight.gate = 42.0
	pad = HOME
	_descending = true
	_by_computer = true
	seat.face(Vector2(-0.16, -0.24))
	seat.say_hint(AUTO_HINT)
	_say("descent")
	_place()
	var base := MoonBase.of(self)
	if base != null:
		base.tell(&"launched", {"pad": ""})


## Lands where there is room, without help.
func _set_down() -> void:
	_setting_down = true
	_by_computer = true
	var ahead := flight.speed * Vector3(1, 0, 1)
	flight.goal = free_spot(_inside_map(flight.at + ahead * ahead.length() * 0.35))
	flight.gate = 0.0
	flight.guided = true
	seat.say_hint(DOWN_HINT)


func _inside_map(where: Vector3) -> Vector3:
	var off := (where - MoonBase.middle) * Vector3(1, 0, 1)
	return MoonBase.middle + off.limit_length(MoonLanderFlight.LAND_REACH - 10.0)


func _go_home() -> void:
	_setting_down = false
	_engine.stop()
	stand_at(MoonGround.place(HOME), HOME_YAW)
	take_place()
	Captions.say(self, "Home. We'll call that one a rehearsal.")


## The switch at the home pad: she comes back by herself, for the player to watch.
func come_home() -> bool:
	if state != State.STANDING or is_home():
		return false
	var home := MoonGround.place(HOME)
	var way := ((global_position - home) * Vector3(1, 0, 1)).normalized()
	flight.fuel = 100.0
	flight.reserve = MoonLanderFlight.RESERVE
	_take_off()
	state = State.COMING_HOME
	flight.at = home + way * 150.0 + Vector3.UP * 85.0
	flight.speed = -way * 13.0 + Vector3.DOWN * 3.0
	flight.yaw = atan2(-way.x, -way.z)
	flight.guided = true
	flight.goal = home
	flight.gate = 0.0
	_by_computer = true
	_place()
	set_process(true)
	return true


func _process(delta: float) -> void:
	_time += delta
	match state:
		State.BOARDING:
			_climb()
		State.READY:
			flight.fuel = move_toward(flight.fuel, 100.0, delta * 7.0)
			panel.refresh(flight, _about(), delta)
		State.LEAVING:
			if _time > 100.0:
				var along := 1.0 - (_time - 100.0) / (CLIMB_SECONDS * 0.7)
				_eyes.transform = _on_ladder(maxf(along, 0.0))
				if along <= 0.0:
					_let_down()
		State.FLYING, State.COMING_HOME:
			if not held:
				_fly(delta)
		State.HOPPING:
			_hop(delta)
	if state in [State.READY, State.FLYING, State.HOPPING, State.COMING_HOME]:
		_spring(delta)
		_animate(delta)


func _climb() -> void:
	var along := clampf(_time / CLIMB_SECONDS, 0.0, 1.0)
	_eyes.transform = _on_ladder(smoothstep(0.0, 1.0, along))
	var rung := int(along * 7.0)
	if rung > _rung:
		_rung = rung
		_hear("rung", -12.0, randf_range(0.92, 1.08))
	if along >= 1.0 and not _is_fading:
		_hear("hatch", -8.0)
		_fade(take_place, 0.25)


func _fly(delta: float) -> void:
	if state == State.FLYING:
		_read_stick()
	else: # Nobody under her, please.
		var who := MoonBase.of(self).player() if MoonBase.of(self) != null else null
		var under := who != null and ((who.global_position - flight.goal) * Vector3(1, 0, 1)).length() < 6.5
		flight.gate = 14.0 if under else 0.0
		if under and flight.height() < 22.0 and not _warned.has(&"clear"):
			_warned[&"clear"] = true
			Captions.say(self, "Stand clear of the pad.")
	flight.step(delta)
	_seconds += delta
	if _descending and flight.guided and not _setting_down and flight.height() < flight.gate + 4.0 and ((flight.goal - flight.at) * Vector3(1, 0, 1)).length() < 14.0:
		_take_over()
		flight.climb = -0.5
	_call_out(delta)
	if flight.height() <= 0.0:
		_touch_down()
	else:
		_place()


func _place() -> void:
	var turned := flight.basis()
	global_transform = Transform3D(turned, flight.at + Vector3.UP * WAIST - turned.y * WAIST)


func _call_out(delta: float) -> void:
	_alarm = maxf(_alarm - delta, 0.0)
	var above := flight.height() * FEET
	if state == State.FLYING:
		if _descending and not _alarmed and above < 1000.0:
			_alarmed = true
			_alarm = 7.0
			_hear("alarm", -8.0)
			get_tree().create_timer(1.7).timeout.connect(_say.bind("alarm"))
		for mark: Array in [[300.0, "three_hundred"], [100.0, "hundred"], [62.0, "sixty"], [31.0, "thirty"]]:
			var sink := -flight.speed.y * FEET
			if above <= mark[0] and _seen_above > mark[0] and _seen_above < 9000.0 and (mark[1] != "sixty" or absf(sink - 2.5) < 0.8):
				_say(mark[1])
		if flight.fuel < MoonLanderFlight.LOW:
			_say_once("low_fuel")
		if flight.fuel <= 0.0:
			_say_once("reserve")
		if flight.at_edge:
			_say_once("edge")
	_seen_above = above
	if not _contact and above < 5.0 and flight.speed.y < 0.0:
		_contact = true
		if state == State.FLYING:
			_hear("contact", -12.0)
			_say("contact")
	elif _contact and above > 12.0:
		_contact = false


func _say(id: String) -> void:
	if state != State.FLYING and state != State.HOPPING and state != State.READY:
		return
	_voice.speak("moon_lander/" + id)
	_voice.bus = &"Master" # Over the headset, so the suit doesn't muffle it.


func _say_once(id: StringName) -> void:
	if not _warned.has(id):
		_warned[id] = true
		_say(id)


# Down again -----------------------------------------------------------------------------------


func _touch_down() -> void:
	_touch = flight.speed.length()
	var down := absf(flight.speed.y)
	var across := flight.speed * Vector3(1, 0, 1)
	var free := free_spot(flight.at + across * 0.5)
	_press_speed = clampf(down * 0.8, 0.15, 2.2)
	flight.engine = false
	flight.throttle = 0.0
	_engine.stop()
	_hear("stop", -4.0)
	_hear("touchdown", clampf(-14.0 + down * 5.0, -14.0, 3.0))
	var base := MoonBase.of(self)
	if base != null:
		base.tell(&"thump", {"at": flight.at, "size": clampf(0.2 + _touch * 0.2, 0.0, 1.0)})
	var way := ((free - flight.at) * Vector3(1, 0, 1)).length()
	_place()
	_hop_from = global_transform
	_hop_to = resting(free, flight.yaw)
	_hop_high = clampf(down * down * 0.09, 0.0, 2.5) + (0.8 + way * 0.06 if way > 0.6 else 0.0)
	# As long as a thing thrown that high takes to come down.
	_hop_long = maxf(2.0 * sqrt(2.0 * _hop_high / MoonBase.GRAVITY), 0.45)
	_time = 0.0
	if state == State.COMING_HOME:
		_settle()
		return
	state = State.HOPPING


func _hop(_delta: float) -> void:
	var along := clampf(_time / _hop_long, 0.0, 1.0)
	var at := _hop_from.origin.lerp(_hop_to.origin, along) + Vector3.UP * _hop_high * 4.0 * along * (1.0 - along)
	var turned := _hop_from.basis.get_rotation_quaternion().slerp(_hop_to.basis.get_rotation_quaternion(), smoothstep(0.0, 1.0, along))
	global_transform = Transform3D(Basis(turned), at)
	flight.at = at
	flight.speed = Vector3.ZERO
	flight.lean = Vector2.ZERO
	if along >= 1.0:
		if _hop_high > 0.15:
			_press_speed = 0.6
			_hear("touchdown", -9.0, 1.1)
		_settle()


func _settle() -> void:
	var came_home := state == State.COMING_HOME
	stand_at(_hop_to.origin, flight.yaw)
	flight.at = global_position
	var here := pad_at(global_position)
	var base := MoonBase.of(self)
	if base != null:
		base.tell(&"landed", {"pad": here, "speed": _touch})
	if came_home:
		if seat.player == null:
			_time = 0.0
			get_tree().create_timer(2.0).timeout.connect(func() -> void:
				if state == State.STANDING:
					set_process(false))
		return
	landings += 1
	for id: String in ["far_pad", "rim_pad"]:
		if here == id:
			MoonBase.enter(self, id)
	if _descending:
		MoonBase.enter(self, "descent")
	if _touch < 0.5 and not _by_computer:
		MoonBase.enter(self, "feather")
	var middle := (MoonGround.place(here) - global_position) * Vector3(1, 0, 1) if not here.is_empty() else Vector3.ZERO
	var fuel_left := flight.fuel
	var flown := {"speed": _touch * FEET, "off": middle.length() * FEET if not here.is_empty() else -1.0, "fuel": fuel_left, "pad": here}
	flown["marks"] = marks(flown)
	take_place()
	flight.fuel = fuel_left
	if _by_computer:
		Captions.say(self, "Down. The computer gets the credit for that one.", 5.0)
	else:
		last = flown
		if best.is_empty() or float(flown.marks) > float(best.marks):
			best = flown.duplicate()
		if base != null:
			base.memory["lander_best"] = best
		Captions.say(self, _verdict(flown), 8.0)
		if _touch < 0.5:
			_say("feather")
	_write_log()


## Out of a hundred: how softly, how near the middle, and what was left in the tank.
static func marks(flown: Dictionary) -> float:
	var off := float(flown.off)
	return clampf(100.0 - float(flown.speed) * 6.0 - (14.0 if off < 0.0 else minf(maxf(off - 3.0, 0.0) * 0.6, 20.0)) - (100.0 - float(flown.fuel)) * 0.1, 0.0, 100.0)


static func letter(points: float) -> String:
	return "A" if points >= 82.0 else ("B" if points >= 68.0 else ("C" if points >= 50.0 else "D"))


func _verdict(flown: Dictionary) -> String:
	var where := "%d feet from the middle" % roundi(flown.off) if float(flown.off) >= 0.0 else "nowhere in particular"
	var line := "Down at %.1f feet a second, %s. Mark: %s." % [flown.speed, where, letter(flown.marks)]
	if float(flown.speed) > 6.5:
		line += " " + HARD[landings % HARD.size()]
	return line


func _write_log() -> void:
	var lines := PackedStringArray(["LANDINGS          FT/S  OFF  FUEL  MARK"])
	for row: Array in CREW:
		var points := marks({"speed": row[1], "off": row[2], "fuel": row[3]})
		lines.append("%-16s %5.1f  %3d  %3d%%   %s" % [row[0], row[1], row[2], row[3], letter(points)])
	for ours: Array in [["YOU, AT BEST", best], ["YOU, JUST NOW", last]]:
		var flown: Dictionary = ours[1]
		if not flown.is_empty():
			lines.append("%-16s %5.1f  %3s  %3d%%   %s" % [ours[0], flown.speed, "--" if float(flown.off) < 0.0 else str(roundi(flown.off)), roundi(flown.fuel), letter(flown.marks)])
	panel.write_log(lines)


# What moves -----------------------------------------------------------------------------------


func _about() -> Dictionary:
	var off := Basis(Vector3.UP, -flight.yaw) * (MoonGround.place(pad) - flight.at)
	var program := "00"
	if _alarm > 0.0:
		program = "1202"
	elif state == State.FLYING:
		program = "64" if flight.guided else ("66" if flight.assist else "67")
	elif state == State.READY:
		program = "68"
	return {"seconds": _seconds, "contact": _contact, "alarm": _alarm > 0.0, "program": program, "off": Vector2(-off.x, off.z)}


func _spring(delta: float) -> void:
	var rest := 0.05 if state != State.FLYING and state != State.COMING_HOME else -0.08
	var left := minf(delta, 0.1)
	while left > 0.0:
		var bit := minf(left, 0.008)
		_press_speed += ((rest - _press) * 55.0 - _press_speed * 7.0) * bit
		_press = clampf(_press + _press_speed * bit, -0.1, 0.3)
		left -= bit
	_hull.position.y = -_press


func _animate(delta: float) -> void:
	var flying := flight.engine
	var above := flight.height()
	if seat.player != null:
		if state != State.READY:
			panel.refresh(flight, _about(), -1.0 if held else delta)
		_stick.rotation = Vector3(flight.stick.y * 0.3, -flight.turn * 0.4, flight.stick.x * 0.3)
		_lift.position.y = 4.0 + flight.lift * 0.02
		var shake := flight.throttle * 0.0012 if flying and not held else 0.0
		_eyes.position = EYE + Vector3(randf_range(-shake, shake), randf_range(-shake, shake), 0)
		_engine.volume_db = lerpf(_engine.volume_db, linear_to_db(0.08 + flight.throttle * 0.55) if flying else -60.0, 1.0 - exp(-8.0 * delta))
		_engine.pitch_scale = 0.85 + flight.throttle * 0.35
	elif state == State.COMING_HOME: # Only what comes up through the ground.
		_engine.volume_db = -34.0
	_look_sun -= delta
	if _look_sun <= 0.0 or held:
		_look_sun = 0.35
		var wanted := lerpf(_sun_at(flight.at), 1.0, smoothstep(5.0, 40.0, above))
		_sunlit = wanted if held else move_toward(_sunlit, wanted, 0.35)
		var base := MoonBase.of(self)
		_skin.set_shader_parameter(&"sunlit", _sunlit * (base.daylight if base != null else 1.0))
	_blow(delta, above)
	_throw_shadow(above)
	for jet: MeshInstance3D in _jets:
		var push: Vector2 = jet.get_meta(&"push")
		var power := clampf(push.x * flight.puffs.x + push.y * flight.puffs.y, 0.0, 1.0)
		if state == State.HOPPING:
			power = 0.0
		if power > 0.02 and not jet.visible and seat.player != null:
			_hear("puff", -20.0, randf_range(0.9, 1.1))
		jet.visible = power > 0.02
		(jet.material_override as ShaderMaterial).set_shader_parameter(&"power", power)


## Whether the sun reaches a point, by walking toward it over the land.
func _sun_at(where: Vector3) -> float:
	var eye := where + Vector3.UP * 3.0
	var far := 3.0
	while far < 260.0:
		var on := eye + MoonBase.SUN_AT * far
		if MoonGround.height(on) > on.y:
			return 0.0
		far *= 1.12
	return 1.0


func _blow(delta: float, above: float) -> void:
	var amount := smoothstep(16.0, 2.5, above) * clampf(flight.throttle * 2.4, 0.0, 1.0) if flight.engine else 0.0
	_clock += delta * (0.7 + flight.throttle)
	for sheet: MeshInstance3D in _dust:
		sheet.visible = amount > 0.01
		if not sheet.visible:
			continue
		var look := sheet.material_override as ShaderMaterial
		_lay(look)
		sheet.global_transform = Transform3D(Basis.IDENTITY, flight.at + Vector3.DOWN * above - flight.basis().y * Vector3(1, 0, 1) * above)
		look.set_shader_parameter(&"strength", amount)
		look.set_shader_parameter(&"clock", _clock)
		look.set_shader_parameter(&"sunlit", _sun_at(Vector3(flight.at.x, flight.at.y - above, flight.at.z)))


func _throw_shadow(above: float) -> void:
	var on := above < 130.0 and state in [State.FLYING, State.COMING_HOME] and _sunlit > 0.05
	_shadow.visible = on
	if not on:
		return
	var waist := flight.at + Vector3.UP * WAIST
	var to := MoonBase.SUN_AT
	var spot := waist
	var drop := above + WAIST
	for i: int in 4: # The land may rise or fall between here and there.
		spot = waist - to * (drop / to.y)
		drop = waist.y - MoonGround.height(spot)
	var look := _shadow.material_override as ShaderMaterial
	_lay(look)
	_shadow.global_transform = Transform3D(Basis(Vector3.UP, atan2(to.x, to.z)), spot)
	look.set_shader_parameter(&"ship", waist)
	look.set_shader_parameter(&"strength", _sunlit * (1.0 - smoothstep(80.0, 130.0, above)))


## Lets a shader lie on the land, by the land's own picture of its heights.
func _lay(look: ShaderMaterial) -> void:
	if look.get_shader_parameter(&"heights") != null:
		return
	var tile := MoonGround._here.get_node_or_null(^"Land").get_child(0) as MeshInstance3D if MoonGround._here != null else null
	if tile != null:
		var land := tile.material_override as ShaderMaterial
		look.set_shader_parameter(&"heights", land.get_shader_parameter(&"heights"))
		look.set_shader_parameter(&"size", land.get_shader_parameter(&"size"))
		look.set_shader_parameter(&"middle", MoonBase.middle)


# For pictures, and saving ----------------------------------------------------------------------


## Holds a moment of flight still: where she is from the middle of the map, how high above the
## ground, which way she faces in degrees, and how fast she goes, as the pilot feels it.
func hold_moment(x: float, above: float, z: float, facing: float, right: float, up: float, ahead: float, guided := false) -> void:
	take_place()
	_take_off()
	flight.at = MoonBase.middle + Vector3(x, 0, z)
	flight.at.y = MoonGround.height(flight.at) + above
	flight.yaw = deg_to_rad(facing)
	flight.speed = Basis(Vector3.UP, flight.yaw) * Vector3(-right, up, ahead)
	flight.lean = Vector2(-0.10, 0.04)
	flight.throttle = 0.42
	flight.fuel = 61.0
	flight.guided = guided
	_seconds = 83.0
	pad = HOME
	held = true
	_seen_above = 9999.0
	_contact = above < 1.5
	_place()
	seat.face(Vector2(-0.22, -0.22))
	_animate(0.02)
	set_process(true)


## The same, seen by somebody standing on the ground, as when she comes home by herself.
func hold_outside(above: float, eye_x: float, eye_z: float) -> void:
	hold_moment(-44, above, 34, 200, 0, -0.8, 0)
	flight.puffs = Vector3(1, 1, 0)
	var eye := MoonBase.middle + Vector3(eye_x, 0, eye_z)
	eye.y = MoonGround.height(eye) + 1.67
	seat.view.top_level = true
	seat.view.look_at_from_position(eye, flight.at + Vector3.UP * 2.5)


func capture() -> Dictionary:
	var at := MoonGround.place(HOME) if state in [State.FLYING, State.HOPPING, State.COMING_HOME] else global_position
	var facing := HOME_YAW if state in [State.FLYING, State.HOPPING, State.COMING_HOME] else flight.yaw
	return {"at": [at.x - MoonBase.middle.x, at.z - MoonBase.middle.z], "yaw": facing, "best": best, "last": last, "landings": landings, "assist": flight.assist}


func restore(saved: Dictionary) -> void:
	best = (saved.get("best", {}) as Dictionary).duplicate()
	last = (saved.get("last", {}) as Dictionary).duplicate()
	landings = int(saved.get("landings", 0))
	flight.assist = bool(saved.get("assist", true))
	var at: Array = saved.get("at", [])
	if at.size() == 2:
		var where := MoonBase.middle + Vector3(at[0], 0, at[1])
		if Vector2(at[0], at[1]).length() > MoonLanderFlight.LAND_REACH + 15.0:
			where = MoonGround.place(HOME)
		where.y = MoonGround.height(where)
		stand_at(where, float(saved.get("yaw", HOME_YAW)))
