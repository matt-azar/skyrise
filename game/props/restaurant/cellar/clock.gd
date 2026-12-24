class_name RestCellarClock
extends Prop
## The office clock, stopped at five to eight. The key of the cellar's grille hangs on its
## pendulum. Take the key and it goes on, from where it was.

const FROM := 7.0 + 55.0 / 60.0
const SWING := 0.12

var key_here := true
var open := false
var gone := 0.0 ## Seconds the clock has run.

var _door: Node3D
var _door_handle: Interactable
var _key: Node3D
var _key_handle: Interactable
var _pendulum: Node3D
var _hour: Node3D
var _minute: Node3D
var _beat := 0.0
var _side := 1.0


func _ready() -> void:
	remember()
	var face := pivot(Vector3(0, 0.3, 0.075))
	cylinder(0.125, 0.012, Vector3.ZERO, "#efe6cf r0.5", face).rotation.x = PI / 2.0
	for i: int in 12:
		var way := Vector3(sin(i * TAU / 12.0), cos(i * TAU / 12.0), 0)
		var numeral := words(["XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"][i], 0.026, way * 0.1 + Vector3(0, 0, 0.008), Color("1d1a18"), "serif_bold", face)
		numeral.rotation.z = -i * TAU / 12.0
		numeral.visibility_range_end = 9.0
	_hour = pivot(Vector3(0, 0, 0.011), face)
	box(Vector3(0.008, 0.066, 0.002), Vector3(0, 0.027, 0), "#1d1a18 r0.6", _hour)
	_minute = pivot(Vector3(0, 0, 0.014), face)
	box(Vector3(0.005, 0.1, 0.002), Vector3(0, 0.042, 0), "#1d1a18 r0.6", _minute)
	ball(0.008, Vector3(0, 0, 0.014), "#b08a45 r0.3 m0.85", face)
	_pendulum = pivot(Vector3(0, 0.14, 0.03))
	cylinder(0.003, 0.32, Vector3(0, -0.16, 0), "#b08a45 r0.3 m0.85", _pendulum)
	var bob := RestCellarThings.turned(_pendulum, [Vector2(0, 0), Vector2(0.036, 0.004), Vector2(0.038, 0.009), Vector2(0, 0.014)], "#b08a45 r0.25 m0.85", Vector3(0, -0.33, -0.004))
	bob.rotation.x = PI / 2.0
	_key = pivot(Vector3(0.0, -0.31, 0.02), _pendulum)
	_draw_key(_key)
	_key_handle = handle("Take the key", Vector3(0.12, 0.2, 0.06), Vector3(0, -0.05, 0.02), _take, _key)
	_door = pivot(Vector3(-0.13, -0.1, 0.082))
	var frame := "rest_wood_loose"
	for bar: Array in [[Vector3(0.26, 0.022, 0.018), Vector3(0.13, 0.19, 0)], [Vector3(0.26, 0.022, 0.018), Vector3(0.13, -0.19, 0)], [Vector3(0.022, 0.4, 0.018), Vector3(0.011, 0, 0)], [Vector3(0.022, 0.4, 0.018), Vector3(0.249, 0, 0)]]:
		rounded(bar[0], 0.005, bar[1], frame, _door)
	box(Vector3(0.22, 0.36, 0.003), Vector3(0.13, 0, 0), "#dcebe4 r0.05 a0.16", _door)
	ball(0.008, Vector3(0.249, 0, 0.013), "#b08a45 r0.3 m0.85", _door)
	_door_handle = handle("", Vector3(0.26, 0.4, 0.04), Vector3(0.13, 0, 0.01), func(_player: Player) -> void: _swing(not open), _door)
	_swing(false, true)
	_show_time()
	set_process(false)
	FloorManager.when_complete(_look_for_key)


## The way a key lies flat, bow up, facing +Z.
static func _draw_key(root: Node3D) -> void:
	var bow := PackedVector3Array()
	for i: int in 13:
		bow.append(Vector3(cos(i * TAU / 12.0) * 0.016, sin(i * TAU / 12.0) * 0.016, 0))
	var brass := Blocks.material("#7a6034 r0.45 m0.8")
	RestCellarThings.meshed(root, Shapes.tube(bow, 0.0035, brass, 6))
	RestCellarThings.meshed(root, Shapes.tube(PackedVector3Array([Vector3(0, -0.016, 0), Vector3(0, -0.095, 0)]), 0.0042, brass, 8))
	for i: int in 2:
		RestCellarThings.meshed(root, Blocks.box_mesh(Vector3(0.018, 0.009, 0.004), "#7a6034 r0.45 m0.8"), Vector3(0.012, -0.075 - i * 0.015, 0))


## The key is only gone for good once it has opened the grille.
func _look_for_key() -> void:
	var grille := get_parent().get_node_or_null(^"CellarGrille") as RestCellarGrille
	if not key_here and grille != null and not grille.open and not Hands.has(self, RestCellarGrille.KEY):
		key_here = true
	_show()


func _take(player: Player) -> void:
	key_here = false
	var held := Held.new(StringName(RestCellarGrille.KEY), "Key tagged “M. P.”", Vector3(0.05, 0.02, 0.12))
	var lying := Node3D.new()
	lying.rotation.x = -PI / 2.0
	lying.position.y = 0.005
	held.add_child(lying)
	_draw_key(lying)
	held.pose = Transform3D(Basis.from_euler(Vector3(1.1, 0.5, 0)), Vector3(0.2, -0.2, -0.45))
	sound("hotel_key", Vector3(0, -0.15, 0.05), -6.0)
	Hands.of(player).take(held)
	Captions.say(self, "The pendulum moves. It is five to eight, and then it isn't.")
	_show()


func _swing(now: bool, instant := false) -> void:
	open = now
	_door_handle.prompt = "Close the clock" if now else "Open the clock"
	_key_handle.collision_layer = Interactable.LAYER if now and key_here else 0
	var turn := -1.9 if now else 0.0
	if instant:
		_door.rotation.y = turn
	else:
		sound("cupboard_open" if now else "cupboard_close", _door.position, -14.0, 1.4)
		create_tween().tween_property(_door, ^"rotation:y", turn, 0.4).set_trans(Tween.TRANS_SINE)


func _show() -> void:
	_key.visible = key_here
	_key_handle.collision_layer = Interactable.LAYER if open and key_here else 0
	if key_here:
		_pendulum.rotation.z = 0.0
	set_process(not key_here)


func _process(delta: float) -> void:
	gone += delta
	_beat += delta
	_pendulum.rotation.z = SWING * sin(_beat * PI)
	if signf(cos(_beat * PI)) != _side: # One tick a second, at the ends of the swing.
		_side = -_side
		sound("office80_clock_tick", Vector3(0, 0.2, 0.05), -20.0, 1.0 if _side > 0.0 else 0.94)
		_show_time()


func _show_time() -> void:
	var hours := FROM + gone / 3600.0
	_minute.rotation.z = -fmod(hours, 1.0) * TAU
	_hour.rotation.z = -fmod(hours, 12.0) / 12.0 * TAU


func capture() -> Dictionary:
	return {"key": key_here, "gone": gone, "open": open}


func restore(state: Dictionary) -> void:
	key_here = bool(state.get("key", true))
	gone = float(state.get("gone", 0.0))
	_swing(bool(state.get("open", false)), true)
	_show()
	_show_time()
