class_name DeepFishing
extends Prop
## A rod on a rest beside the canal. Cast, watch the float, and strike when it goes
## under. What comes up is seldom a fish. Catches are listed on the board.
## The origin is at the edge of the water, which lies toward -Z.

const CATCHES: Array[Array] = [
	["fish", "A fish with no eyes. You let it go."],
	["boot", "A lady's button boot, left."],
	["key", "A brass key. The tag says ROOM 2508."],
	["fish", "The same fish, by the look of it."],
	["bottle", "A bottle of Hale's Ginger Beer, full. Better not."],
	["button", "An elevator button. It says B10."],
	["cup", "A china cup, still warm."],
	["key", "A typed badge: IVY, TEMPORARY."],
	["boot", "The other button boot. It's also a left."],
	["fish", "A fish with one eye. It seems pleased about it."],
	["cup", "A doorknob. Something is still holding the other side of the line for a moment."],
	["button", "A streetcar token, dated next year."],
]
const CAST := Vector3(-0.6, -0.33, -2.4)

var caught := 0
var state_now := "rest" # rest, waiting, biting or shown.
var station_here: PropStation

var _rod: Node3D
var _float: Node3D
var _line: MeshInstance3D
var _prize: Node3D
var _until := 0.0
var _board: Label3D
var _nibble := 0.0


func _ready() -> void:
	remember()
	_rod = pivot(Vector3(0.35, 0.62, 0.1))
	tube([Vector3(0, 0, 0.55), Vector3(0, 0.02, -0.2)] as Array[Vector3], 0.017, "#6b5130 r0.8", _rod)
	tube([Vector3(0, 0.02, -0.2), Vector3(0, 0.08, -1.0), Vector3(0, 0.1, -1.9)] as Array[Vector3], 0.008, "#a5854e r0.6", _rod)
	cylinder(0.045, 0.04, Vector3(0.03, -0.03, 0.2), "#8a7547 r0.36 m0.75", _rod).rotation.z = PI / 2.0
	tube([Vector3(0.35, 0, 0.0), Vector3(0.35, 0.56, 0.0)] as Array[Vector3], 0.018, "deep_wood_own")
	tube([Vector3(0.29, 0.66, 0), Vector3(0.35, 0.56, 0), Vector3(0.41, 0.66, 0)] as Array[Vector3], 0.012, "deep_wood_own")
	_float = pivot(Vector3.ZERO)
	lathe([Vector2(0, -0.05), Vector2(0.018, -0.01), Vector2(0.02, 0.02), Vector2(0.004, 0.05), Vector2(0.003, 0.11)] as Array[Vector2], Vector3.ZERO, "#b03a2a r0.4", _float)
	_line = part(Blocks.cylinder_mesh(Vector3(0.004, 1, 0.004), "#cfc8b0 r0.7"), Vector3.ZERO)
	_prize = pivot(Vector3.ZERO)
	box(Vector3(0.5, 0.42, 0.02), Vector3(0.95, 0.75, 0.42), "#1d2422 r0.7").rotation.y = -0.5
	box(Vector3(0.05, 0.6, 0.05), Vector3(0.95, 0.3, 0.41), "deep_wood_own")
	_board = words("", 0.042, Vector3(0.944, 0.75, 0.434), Color("d9d8cc"), "hand")
	_board.rotation.y = -0.5
	station_here = station("Fish", "[Space]  Cast      [Esc]  Put the rod down", Vector3(0.9, 0.9, 0.7), Vector3(0.1, 0.55, 0.25), Vector3(0, 1.35, 0.75), CAST)
	station_here.pressed.connect(_on_pressed)
	station_here.finished.connect(func() -> void: _set_state("rest"))
	_set_state("rest")
	_show()


func _on_pressed(event: InputEvent) -> void:
	if not event.is_action_pressed(&"fire") or event.is_echo():
		return
	match state_now:
		"rest", "shown":
			cast()
		"waiting":
			sound("deep_plop", CAST, -14.0, 1.3)
			Captions.say(self, "Too soon. The float hadn't gone under.")
			_set_state("rest")
		"biting":
			_land()


func cast() -> void:
	sound("deep_throw", _rod.position, -14.0)
	_set_state("waiting")
	_until = 2.5 + randf() * 5.0
	var tween := create_tween()
	tween.tween_property(_rod, ^"rotation:x", 0.5, 0.25)
	tween.tween_property(_rod, ^"rotation:x", -0.12, 0.18)
	tween.tween_callback(func() -> void:
		sound("deep_plop", CAST, -8.0)
		_ripple(1.0))


func _land() -> void:
	var one: Array = CATCHES[caught % CATCHES.size()]
	caught += 1
	fact("deep_fishing")
	DeepWaters.of(self).note("catch", caught)
	sound("deep_splash", CAST, -10.0, 1.4)
	_ripple(1.6)
	Captions.say(self, one[1], 4.5)
	_dress(one[0])
	_set_state("shown")
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_rod, ^"rotation:x", 0.42, 0.5)
	_show()


func _set_state(to: String) -> void:
	state_now = to
	_float.visible = to != "shown"
	_prize.visible = to == "shown"
	if to == "rest":
		_rod.rotation.x = 0.0
	station_here.say_hint({"rest": "[Space]  Cast      [Esc]  Put the rod down", "waiting": "Wait for the float to go under", "biting": "[Space]  Strike!", "shown": "[Space]  Cast again      [Esc]  Put the rod down"}[to])
	_hang()


func _process(delta: float) -> void:
	if state_now == "rest":
		return
	_nibble += delta
	if state_now in ["waiting", "biting"]:
		_until -= delta
		if state_now == "waiting" and _until < 0.0:
			_until = 1.7
			_set_state("biting")
			sound("deep_plop", CAST, -8.0, 0.8)
			_ripple(1.4)
		elif state_now == "biting" and _until < 0.0:
			Captions.say(self, "It got away.")
			_until = 2.5 + randf() * 4.0
			_set_state("waiting")
	_hang()


func _hang() -> void:
	var tip := _rod.transform * Vector3(0, 0.1, -1.9)
	var end := tip + Vector3(0, -0.35, 0)
	match state_now:
		"waiting":
			end = CAST + Vector3(0, sin(_nibble * 2.0) * 0.008, 0)
		"biting":
			end = CAST + Vector3(sin(_nibble * 9.0) * 0.03, -0.12, 0)
		"shown":
			end = tip + Vector3(sin(_nibble * 1.8) * 0.05, -0.5, 0)
	_float.position = end
	_prize.position = end
	var way := end - tip
	_line.transform = Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())) * Basis.from_scale(Vector3(1, way.length(), 1)), tip + way / 2.0)


func _dress(kind: String) -> void:
	for old: Node in _prize.get_children():
		old.free()
	match kind:
		"fish":
			part(Shapes.sphere(Vector3(0.05, 0.3, 0.09), Blocks.material("#b9b6a8 r0.25 m0.3"), 12), Vector3(0, -0.16, 0), _prize)
			box(Vector3(0.008, 0.09, 0.12), Vector3(0, -0.34, 0), "#8d8b80 r0.4", _prize)
		"boot":
			rounded(Vector3(0.08, 0.26, 0.1), 0.02, Vector3(0, -0.15, 0), "#1e1714 r0.4", _prize)
			rounded(Vector3(0.075, 0.07, 0.22), 0.03, Vector3(0, -0.29, 0.06), "#1e1714 r0.4", _prize)
		"key":
			cylinder(0.03, 0.008, Vector3(0, -0.04, 0), "#8a7547 r0.36 m0.75", _prize).rotation.x = PI / 2.0
			box(Vector3(0.01, 0.1, 0.006), Vector3(0, -0.11, 0), "#8a7547 r0.36 m0.75", _prize)
			box(Vector3(0.06, 0.09, 0.003), Vector3(0.05, -0.1, 0), "#d8cda8 r0.8", _prize)
		"bottle":
			lathe([Vector2(0, -0.3), Vector2(0.04, -0.3), Vector2(0.042, -0.14), Vector2(0.015, -0.06), Vector2(0.015, 0)] as Array[Vector2], Vector3.ZERO, "#2f5a3a r0.1 a0.75", _prize)
		"cup":
			lathe([Vector2(0, -0.12), Vector2(0.03, -0.12), Vector2(0.05, -0.03), Vector2(0.046, -0.03), Vector2(0.026, -0.11)] as Array[Vector2], Vector3.ZERO, "#e8e4d8 r0.2", _prize)
		_:
			cylinder(0.035, 0.012, Vector3(0, -0.05, 0), "#8a7547 r0.36 m0.75", _prize).rotation.x = PI / 2.0
	Blocks.light_from_probes(_prize)


func _ripple(strength: float) -> void:
	var spot := to_global(CAST)
	DeepWaters.of(self).ripple(Vector2(spot.x, spot.z), strength)


func _show() -> void:
	_board.text = "TAKEN HERE\n%s\nfish: %d" % ["|" .repeat(mini(caught, 24)) if caught > 0 else "nothing yet", range(caught).filter(func(i: int) -> bool: return CATCHES[i % CATCHES.size()][0] == "fish").size()]


func capture() -> Dictionary:
	return {"caught": caught}


func restore(state: Dictionary) -> void:
	caught = int(state.caught)
	_show()
