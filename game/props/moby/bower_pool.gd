class_name MobyBowerPool
extends Prop
## "But far beneath this wondrous world upon the surface, another and still
## stranger world met our eyes as we gazed over the side." A pool half a meter
## deep, with mothers and calves many meters down in it.
##
## A hand kept still in the water brings a calf up. A lance's butt brings a
## mother. They answer whoever hums, or taps on the coaming.

const TOP := 0.44
const LANCE := "moby_bower_lance"
const AWAKE := 15.0
const RINGS := 8
const PATIENCE := 3.2 ## Seconds of a quiet hand before somebody is curious.
const QUIET := 0.75 # Meters per second
const PAUSE := 1.3 # After this the tapping is over.

var rings: Array[Vector4] = []
var whales: Array[MobyBowerWhale] = []
var visitor: MobyBowerWhale ## The one at the edge, if any.
var hand := Vector3(0, TOP, 2.3)
var taps: Array[float] = []
var answered := 0
var met := 0

var _station: PropStation
var _materials: Array[ShaderMaterial] = []
var _hand: Node3D
var _pole: Node3D
var _side := Vector3(0, 0, 1) # From the middle to whoever kneels there
var _goal := Vector2.ZERO
var _still := 0.0
var _speed := 0.0
var _clock := 0.0
var _seen := true
var _scratch: AudioStreamPlayer3D
var _lap: AudioStreamPlayer3D
var _answers: Array[Vector3] = [] # When, pitch, which whale
var _breath: MeshInstance3D
var _breath_age := -1.0
var _next_ring := 0.0
var _said: Dictionary = {}
var _own_sigh := 12.0


func _ready() -> void:
	remember()
	for i: int in RINGS:
		rings.append(Vector4(0, 0, 99, 0))
	MobyBower.add(self, "whales/rim", MobyBower.timber(0.03))
	lathe([Vector2(3.38, 0.02), Vector2(3.38, 0.42), Vector2(3.08, 0.42), Vector2(3.08, 0.02)], Vector3.ZERO, "#0d0b08 r0.9") # So that no light shows between the staves.
	var words := StandardMaterial3D.new()
	words.albedo_texture = MobyBower.picture("band.png")
	words.roughness = 0.8
	words.uv1_scale = Vector3(-1, 1, 1)
	words.emission_enabled = true
	words.emission_texture = words.albedo_texture
	words.emission_energy_multiplier = 0.35
	words.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	MobyBower.add(self, "whales/band", words)
	var bowl := lathe([Vector2(0, 0.02), Vector2(3.07, 0.02), Vector2(3.07, 0.46)], Vector3.ZERO, "#041012")
	bowl.material_override = _wet("deep")
	# The bowl is seen from inside.
	bowl.mesh = _inside_out(bowl.mesh)
	for i: int in 2:
		whales.append(MobyBowerWhale.new(self, false, i))
	for i: int in 3:
		whales.append(MobyBowerWhale.new(self, true, i))
	for whale: MobyBowerWhale in whales:
		_materials.append(whale.skin)
		_materials.append_array(whale.eyes)
	var lake := cylinder(3.04, 0.001, Vector3(0, TOP, 0), "#041012")
	lake.material_override = _wet("lake")
	lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for made: ShaderMaterial in _materials:
		made.set_shader_parameter(&"top", global_position.y + TOP)
		made.set_shader_parameter(&"middle", Vector2(global_position.x, global_position.z))
	_make_hand()
	_make_station()
	for i: int in 4:
		var a := PI / 4.0 + i * PI / 2.0 + 0.27
		var at := Vector3(sin(a) * 3.36, 0.52, cos(a) * 3.36)
		var knob := lathe([Vector2(0, 0), Vector2(0.035, 0), Vector2(0.045, 0.012), Vector2(0.03, 0.03), Vector2(0, 0.035)], at - Vector3(0, 0.02, 0), "#ddd2b8 r0.4")
		knob.rotation.y = a
		handle("Tap the coaming", Vector3(0.24, 0.16, 0.24), at, func(_player: Player) -> void: tap(at)).name = "Tap%d" % (i + 1)
	_breath = MobyBower.vapor(self, Vector2(0.9, 1.3), Vector3.ZERO, {"strength": 0.75, "age": 1.0, "tint": Color("d6e2e0")})
	_breath.hide()
	_scratch = loop("loop_moby_bower_scratch", Vector3(0, TOP, 0), -9.0, 8.0)
	_lap = loop("loop_moby_bower_lap", Vector3(0, TOP, 0), -20.0, 11.0)
	var notice := VisibleOnScreenNotifier3D.new()
	notice.aabb = AABB(Vector3(-3.6, -0.2, -3.6), Vector3(7.2, 1.6, 7.2))
	notice.screen_entered.connect(func() -> void: _seen = true)
	notice.screen_exited.connect(func() -> void: _seen = false)
	add_child(notice)
	_send()


static func _inside_out(mesh: Mesh) -> Mesh:
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var ahead := PackedInt32Array(range(points.size()))
	if arrays[Mesh.ARRAY_INDEX] != null:
		ahead = arrays[Mesh.ARRAY_INDEX]
	ahead.reverse()
	arrays[Mesh.ARRAY_INDEX] = ahead
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made


func _wet(shader: String) -> ShaderMaterial:
	var made := MobyBower.paint(shader)
	_materials.append(made)
	return made


func _make_hand() -> void:
	_hand = pivot(hand)
	var skin := MobyBower.add(self, "green/hand", MobyBower.timber(0.10), Vector3(-0.72, 0, 0), _hand)
	skin.scale = Vector3.ONE * 0.66
	var cuff := lathe([Vector2(0.030, 0), Vector2(0.044, 0.0), Vector2(0.046, 0.05), Vector2(0.052, 0.06), Vector2(0.058, 0.34)], Vector3(-0.10, 0, 0), "#2c3440 r0.95", _hand)
	cuff.rotation.z = PI / 2.0
	_hand.hide()
	_pole = pivot(hand)
	_pole.add_child(MobyBowerLance.make())
	_pole.hide()


func _make_station() -> void:
	_station = station("Trail a hand in the water", "", Vector3(1.05, 0.3, 0.6), Vector3(0, 0.56, 3.2), Vector3(0, 1.42, 3.42), Vector3(0, TOP, 1.7))
	for side: int in 4:
		for part_: int in 3:
			if side == 0 and part_ == 1:
				continue
			var a := side * PI / 2.0 + (part_ - 1) * 0.32
			var at := Vector3(sin(a) * 3.2, 0.56, cos(a) * 3.2)
			Blocks.add_shape(_station, "Side%d%d" % [side, part_], Vector3(1.05, 0.3, 0.6), at - _station.position)
			(_station.get_node("Side%d%d" % [side, part_]) as Node3D).rotation.y = a
	_station.field_of_view = 66.0
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_on_pressed)


# --- The visitor ---

func _begin() -> void:
	var from := to_local(_station.player.global_position) * Vector3(1, 0, 1)
	_side = from.normalized() if from.length() > 0.5 else Vector3(0, 0, 1)
	_goal = Vector2.ZERO
	_still = 0.0
	_aim(0.0)
	hand = _side * 2.9 + Vector3(0, 0.9, 0)
	_place(0.0)
	var pole := Hands.has(self, LANCE)
	_hand.visible = not pole
	_pole.visible = pole
	fact("moby_bower_pool")
	_station.say_hint("[Mouse]  Move the %s, gently      Hold [Space]  Scratch      [Q]  Hum" % ("lance" if pole else "hand"))
	ripple(Vector2(_side.x, _side.z) * 2.3, 0.7)
	sound("moby_bower_dip", _side * 2.4 + Vector3(0, TOP, 0), -12.0)


func _finish() -> void:
	_hand.hide()
	_pole.hide()
	_scratch.stop()
	send_home()


func send_home() -> void:
	if visitor != null:
		visitor.mode = MobyBowerWhale.LEAVE
		visitor.showing = 0.0
		visitor = null


func _aim(lower: float) -> void:
	var eye := _side * (3.50 - 0.1 * lower) + Vector3(0, 1.50 - 0.18 * lower, 0)
	var focus := _side * 1.65 + Vector3(0, TOP - 0.25, 0)
	_station.aim(global_transform * Transform3D(Basis.looking_at(focus - eye, Vector3.UP), eye))


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		move((event as InputEventMouseMotion).screen_relative * 0.0019 * Settings.mouse_sensitivity)
	elif event.is_action_pressed(&"extra"):
		hum()


## Moves the hand's goal: right, and toward the one who kneels.
func move(by: Vector2) -> void:
	_goal = Vector2(clampf(_goal.x + by.x, -0.85, 0.85), clampf(_goal.y + by.y, -0.75, 0.35))


func _place(delta: float) -> void:
	var right := Vector3.UP.cross(_side)
	var goal := _side * (2.35 + _goal.y) + right * _goal.x
	var press := 0.0
	goal.y = TOP + 0.02
	if visitor != null and visitor.mode == MobyBowerWhale.STAY:
		goal.y = TOP + 0.13 # On its brow
		if _station.is_held():
			press = 0.02
			goal += right * sin(_clock * 11.0) * 0.045
	elif _station.is_held():
		goal.y = TOP - 0.07
	goal.y -= press
	var before := hand
	hand = hand.lerp(goal, 1.0 - exp(-8.0 * delta))
	_speed = lerpf(_speed, (hand - before).length() / maxf(delta, 0.001), 1.0 - exp(-10.0 * delta))
	var facing := Basis(-_side, Vector3.UP, right * -1.0).orthonormalized()
	_hand.transform = Transform3D(Basis(Vector3.UP, 0.6) * facing * Basis(Vector3.BACK, -0.28), hand + Vector3(0, 0.02, 0))
	_pole.transform = Transform3D(Basis.looking_at((-_side + Vector3(0, -0.42, 0)).normalized(), Vector3.UP), hand)


## A low note. They stop, and turn, and one of them gives it back.
func hum() -> void:
	sound("moby_bower_hum", _side * 3.3 + Vector3(0, 1.4, 0), -9.0)
	for whale: MobyBowerWhale in whales:
		whale.listening = 7.0
	_answers.append(Vector3(_clock + 2.4, 1.0, -1.0))
	_answers.append(Vector3(_clock + 5.2, 1.45, -1.0))
	_say_once("hum", "They have stopped to listen.", 3.0)


## Knocks on the wood. When the knocking stops they knock it back, with one more.
func tap(from: Vector3) -> void:
	taps.append(_clock)
	sound("moby_bower_tap", from, -7.0, randf_range(0.97, 1.03))
	var in_from := from * Vector3(0.86, 0, 0.86)
	ripple(Vector2(in_from.x, in_from.z), 0.35)
	for whale: MobyBowerWhale in whales:
		whale.listening = maxf(whale.listening, 4.0)


func _reply() -> void:
	var start := _clock + 0.7
	var last := 0.0
	for i: int in taps.size():
		last = taps[i] - taps[0]
		_answers.append(Vector3(start + last, 0.9, 1.0))
	var gap := (last / maxf(taps.size() - 1, 1)) if taps.size() > 1 else 0.45
	_answers.append(Vector3(start + last + gap, 0.9, 1.0))
	if taps.size() >= 3: # And a child tries it too.
		for i: int in taps.size():
			_answers.append(Vector3(start + last + gap + 1.6 + (taps[i] - taps[0]) * 0.8, 1.5, 1.0))
	taps.clear()
	answered += 1


# --- The water ---

func ripple(at: Vector2, strength: float) -> void:
	var oldest := 0
	for i: int in RINGS:
		if rings[i].z > rings[oldest].z:
			oldest = i
	rings[oldest] = Vector4(global_position.x + at.x, global_position.z + at.y, 0.0, strength)


func _send() -> void:
	var values := PackedVector4Array(rings)
	for made: ShaderMaterial in _materials:
		made.set_shader_parameter(&"rings", values)


# --- Every moment ---

func _process(delta: float) -> void:
	_clock += delta
	if not taps.is_empty() and _clock - taps[-1] > PAUSE:
		_reply()
	for i: int in range(_answers.size() - 1, -1, -1):
		if _clock >= _answers[i].x:
			_answer(_answers[i])
			_answers.remove_at(i)
	var near := MobyBower.away(self) < AWAKE
	if near != _lap.playing:
		_lap.playing = near
	if not near or not _seen:
		return
	delta = minf(delta, 0.05)
	for i: int in RINGS:
		rings[i].z += delta
		if rings[i].z > 6.0:
			rings[i].w = 0.0
	if _station.in_use():
		_attend(delta)
	var goal := _place_at_edge() if visitor != null else Transform3D.IDENTITY
	for whale: MobyBowerWhale in whales:
		whale.live(delta, goal)
	_own_sigh -= delta
	if _own_sigh < 0.0: # Now and then a breath breaks somewhere by itself.
		_own_sigh = randf_range(16.0, 30.0)
		var at := Vector2.from_angle(randf() * TAU) * randf_range(0.6, 2.2)
		ripple(at, 0.4)
	if _breath_age >= 0.0:
		_breath_age += delta / 2.4
		(_breath.material_override as ShaderMaterial).set_shader_parameter(&"age", _breath_age)
		if _breath_age > 1.0:
			_breath_age = -1.0
			_breath.hide()
	_send()


func _attend(delta: float) -> void:
	move(_station.stick() * delta * 0.7)
	_place(delta)
	_aim(1.0 if visitor != null and visitor.mode == MobyBowerWhale.STAY else 0.0)
	_still = _still + delta if _speed < QUIET else 0.0
	_next_ring -= delta
	if _next_ring < 0.0 and _speed > 0.06:
		_next_ring = 0.22
		ripple(Vector2(hand.x, hand.z), clampf(_speed * 0.6, 0.08, 0.5))
	if visitor == null:
		if _still > PATIENCE:
			call_up(not Hands.has(self, LANCE))
		return
	var scratching := visitor.mode == MobyBowerWhale.STAY and _station.is_held()
	if scratching != _scratch.playing:
		_scratch.playing = scratching
		_scratch.position = hand
	if scratching:
		visitor.joy += delta
		if _next_ring < 0.0:
			_next_ring = 0.3
			ripple(Vector2(hand.x, hand.z), 0.28)
	if visitor.mode == MobyBowerWhale.STAY:
		visitor.showing = move_toward(visitor.showing, 1.0 if visitor.joy > 2.4 else 0.0, delta * 0.45)
		if visitor.joy > 5.0:
			visitor.joy = 2.5
			spout()


## The nearest child, or mother, comes to see who it is.
func call_up(calf: bool) -> void:
	for whale: MobyBowerWhale in whales:
		if whale.is_calf == calf and (visitor == null or whale.position.distance_to(hand) < visitor.position.distance_to(hand)):
			visitor = whale
	visitor.mode = MobyBowerWhale.COME
	visitor.joy = 0.0
	met += 1
	sound("moby_bower_rise", hand, -10.0, 1.2 if calf else 0.75)
	_say_once("calf" if calf else "cow", "“Like household dogs they came snuffling round us”" if calf else "“Queequeg patted their foreheads; Starbuck scratched their backs with his lance”", 5.0)


## Its nose just past the hand, its brow out of the water and the rest hanging down.
func _place_at_edge() -> Transform3D:
	var calf := visitor.is_calf
	var up := 0.20 if calf else 0.42
	var ahead := (_side + Vector3(0, up, 0)).normalized()
	var roll := visitor.showing * (1.15 if calf else 0.95) + 0.05 * sin(_clock * 0.9)
	var facing := Basis.looking_at(ahead, Vector3.UP) * Basis(Vector3.BACK, roll)
	var right := Vector3.UP.cross(_side)
	var nose := _side * (2.62 if calf else 2.60) + right * (_goal.x * (0.7 if calf else 0.2))
	nose.y = TOP - (0.20 if calf else 0.42) + 0.025 * sin(_clock * 1.3) + (0.05 if _station.is_held() else 0.0)
	return Transform3D(facing, nose)


func spout() -> void:
	if visitor == null:
		return
	var at := visitor.blowhole()
	at.y = maxf(at.y, TOP)
	_breath.position = at
	_breath.scale = Vector3.ONE
	_breath.show()
	_breath_age = 0.0
	sound("moby_bower_blow", at, -5.0, 1.25 if visitor.is_calf else 0.8)
	ripple(Vector2(at.x, at.z), 0.9)
	fact("moby_bower_spout")
	_say_once("spout" if visitor.is_calf else "cow_spout", "It blows. It is warm, and it smells of the whole sea." if visitor.is_calf else "One eye is on you. The other has never left the children.", 5.0)


func _answer(which: Vector3) -> void:
	var whale := whales[0 if which.y < 1.2 else 2]
	var at := Vector3(whale.position.x, TOP, whale.position.z).limit_length(2.6)
	at.y = TOP
	if which.z < 0.0:
		sound("moby_bower_answer", at, -7.0, which.y)
	else:
		sound("moby_bower_click", at, -4.0, which.y)
	ripple(Vector2(at.x, at.z), 0.16)


func _say_once(id: String, text: String, seconds: float) -> void:
	if not _said.has(id):
		_said[id] = true
		Captions.say(self, text, seconds)


func capture() -> Dictionary:
	return {"met": met, "said": _said.keys()}


func restore(state: Dictionary) -> void:
	met = int(state.get("met", 0))
	for id: Variant in state.get("said", []):
		_said[String(id)] = true
