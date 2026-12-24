class_name LabHangarPorch
extends Prop
## Under the gallery the crew built a front porch, with its light on. The light comes
## back on by itself. The chair rocks, the bell rings and the door opens on a wall.

const DOOR_X := 0.55

var is_lit := true
var is_screen_open := false
var is_door_open := false

var _bulb: MeshInstance3D
var _lamp: OmniLight3D
var _screen: Node3D
var _door: Node3D
var _screen_handle: Interactable
var _door_handle: Interactable
var _switch: Interactable
var _rocker: Node3D
var _seat: Seat
var _rock := 0.0
var _clock := 0.0


func _ready() -> void:
	remember()
	_bulb = ball(0.052, Vector3(DOOR_X + 0.82, 1.99, 0.27), "#fff0c4 g3")
	_lamp = lamp(Vector3(DOOR_X + 0.82, 1.85, 0.5), Color("ffd09a"), 0.7, 3.6)
	_switch = handle("Turn off the porch light", Vector3(0.12, 0.18, 0.1), Vector3(DOOR_X + 0.62, 1.2, 0.12), func(_player: Player) -> void:
		sound("switch", Vector3(DOOR_X + 0.62, 1.2, 0.1), -8.0)
		light(not is_lit))
	handle("Ring the bell", Vector3(0.1, 0.14, 0.1), Vector3(DOOR_X - 0.6, 1.2, 0.12), func(_player: Player) -> void: sound("lab_hangar_doorbell", Vector3(DOOR_X, 1.8, 0), -4.0))
	_door = pivot(Vector3(DOOR_X - 0.44, 0.03, 0.075))
	var made := BowlingAssembly.new()
	made.box(Vector3(0.88, 2.02, 0.035), Vector3(0.44, 1.01, 0), "#3f5a4a r0.5")
	for y: float in [0.45, 1.35]:
		for x: float in [0.24, 0.64]:
			made.box(Vector3(0.28, 0.6 if y < 1 else 0.8, 0.008), Vector3(x, y, 0.02), "#4a6856 r0.5")
	made.ball(Vector3.ONE * 0.055, Vector3(0.8, 0.98, 0.05), "#b08a3a r0.3 m0.9", Vector3.ZERO, 12)
	made.text("51", 0.13, Vector3(0.44, 1.9, 0.019), "#e6d6a0 r0.4", "serif_bold")
	part(made.build(), Vector3.ZERO, _door)
	_door_handle = handle("", Vector3(0.86, 1.9, 0.06), Vector3(0.44, 1.0, 0.0), func(_player: Player) -> void: _open_door(not is_door_open), _door)
	_screen = pivot(Vector3(DOOR_X + 0.46, 0.03, 0.135))
	made = BowlingAssembly.new()
	for x: float in [-0.04, -0.88]:
		made.box(Vector3(0.08, 2.04, 0.025), Vector3(x, 1.02, 0), "#e9e4d4 r0.6")
	for y: float in [0.06, 0.95, 1.99]:
		made.box(Vector3(0.9, 0.09, 0.025), Vector3(-0.46, y, 0), "#e9e4d4 r0.6")
	for k: int in 8: # Wire, sparse enough to see through
		made.box(Vector3(0.004, 1.98, 0.002), Vector3(-0.15 - k * 0.09, 1.02, 0), "#3a3c3a r0.7")
	for k: int in 20:
		made.box(Vector3(0.78, 0.004, 0.002), Vector3(-0.46, 0.15 + k * 0.094, 0), "#3a3c3a r0.7")
	made.box(Vector3(0.02, 0.12, 0.03), Vector3(-0.88, 1.05, 0.025), LabHangarKit.STEEL)
	part(made.build(), Vector3.ZERO, _screen)
	_screen_handle = handle("", Vector3(0.88, 1.98, 0.05), Vector3(-0.46, 1.0, 0.0), func(_player: Player) -> void: _open_screen(not is_screen_open), _screen)
	LabHangarKit.faces(self, [["porch_note", Vector2(0.3, 0.186), Vector3(DOOR_X, 1.45, 0.045)]])
	_make_rocker()
	_label()
	FloorManager.when_complete(func() -> void: light(is_lit))


func light(now: bool) -> void:
	is_lit = now
	_bulb.material_override = null if now else Blocks.material("#cfc8b4 r0.2")
	_lamp.visible = now
	_switch.prompt = "Turn %s the porch light" % ("off" if now else "on")
	var lab := SecretLab.of(self)
	if not now and lab != null: # It is never off for long.
		lab.when_unseen(self, Vector3(DOOR_X + 0.82, 1.99, 0.27), func() -> void: light(true), 2.0)


func _label() -> void:
	_screen_handle.prompt = "Close the screen door" if is_screen_open else "Open the screen door"
	_door_handle.prompt = "Close the front door" if is_door_open else "Open the front door"
	_door_handle.collision_layer = Interactable.LAYER if is_screen_open else 0


func _open_screen(now: bool) -> void:
	is_screen_open = now
	if not now and is_door_open:
		_open_door(false)
	sound("creak" if now else "door_close", Vector3(DOOR_X, 1, 0.1), -10.0, 1.2)
	create_tween().tween_property(_screen, "rotation:y", deg_to_rad(86.0) if now else 0.0, 0.6).set_trans(Tween.TRANS_SINE)
	_label()


func _open_door(now: bool) -> void:
	is_door_open = now
	sound("door_open" if now else "door_close", Vector3(DOOR_X, 1, 0.1), -8.0)
	create_tween().tween_property(_door, "rotation:y", deg_to_rad(-86.0) if now else 0.0, 0.6).set_trans(Tween.TRANS_SINE)
	_label()


func _make_rocker() -> void:
	_rocker = pivot(Vector3(-0.95, 0.02, 0.95))
	_rocker.rotation_degrees.y = 18.0
	var wood := "#e9e4d4 r0.55"
	var made := BowlingAssembly.new()
	for x: float in [-0.25, 0.25]:
		var rail: Array[Vector3] = []
		for i: int in 9:
			var way := deg_to_rad(lerpf(-26, 26, i / 8.0))
			rail.append(Vector3(x, 0.93 - cos(way) * 0.91, sin(way) * 0.91))
		made.tube(rail, 0.016, wood, 8)
		for z: float in [-0.2, 0.2]:
			made.tube([Vector3(x, 0.05, z), Vector3(x, 0.66 if z > 0 else 0.42, z * 1.02)], 0.017, wood, 8)
		made.box(Vector3(0.07, 0.022, 0.5), Vector3(x, 0.67, 0.0), wood)
		made.tube([Vector3(x * 0.9, 0.4, -0.2), Vector3(x * 0.86, 0.8, -0.27), Vector3(x * 0.84, 1.16, -0.36)], 0.018, wood, 8)
	for k: int in 7:
		made.box(Vector3(0.062, 0.016, 0.44), Vector3(-0.21 + k * 0.07, 0.42, 0.01), wood)
	for k: int in 6:
		made.box(Vector3(0.045, 0.66, 0.01), Vector3(-0.17 + k * 0.068, 0.8, -0.275), wood, Vector3(-11, 0, 0))
	made.box(Vector3(0.44, 0.1, 0.018), Vector3(0, 1.12, -0.345), wood, Vector3(-11, 0, 0))
	made.rounded(Vector3(0.4, 0.05, 0.38), 0.022, Vector3(0, 0.45, 0.02), "#a5533f r0.95")
	part(made.build(), Vector3.ZERO, _rocker)
	_seat = Seat.new()
	_seat.name = "Seat"
	_seat.size = Vector3(0.6, 1.1, 0.6)
	_seat.position = Vector3(0, 0.48, 0.0)
	_rocker.add_child(_seat)


func _process(delta: float) -> void:
	var goal := 1.0 if _seat.sitter != null else 0.0
	if goal == 0.0 and _rock <= 0.001:
		return
	_rock = move_toward(_rock, goal, delta * 0.4)
	var was := sin(_clock * 2.1)
	_clock += delta
	_rocker.rotation.x = sin(_clock * 2.1) * 0.075 * _rock
	if was > 0.0 and sin(_clock * 2.1) <= 0.0 and _rock > 0.5:
		sound("freight_creak", _rocker.position, -24.0, 0.8)


func capture() -> Variant:
	return {"screen": is_screen_open, "door": is_door_open}


func restore(state: Variant) -> void:
	is_screen_open = bool(state.get("screen", false))
	is_door_open = bool(state.get("door", false)) and is_screen_open
	_screen.rotation.y = deg_to_rad(105.0) if is_screen_open else 0.0
	_door.rotation.y = deg_to_rad(-86.0) if is_door_open else 0.0
	_label()
