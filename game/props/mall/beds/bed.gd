extends Prop
## A bed to try. Its frame and mattress are boxes from data; the bedding, the
## lamp, the tag and how it feels are here. The head is toward -Z.

const Linen := preload("res://game/props/mall/beds/linen.gd")
const Shop := preload("res://game/props/mall/beds/shop.gd")
const HINT := "[Mouse]  Look around     [Space]  Close your eyes     [Esc]  Get up"
const MOTOR_HINT := "[W] [S]  Head     [A] [D]  Feet     [1]-[4]  Memory     [5]  Massage     [Space]  Close your eyes     [Esc]  Get up"

enum { CLOUD, PLANK, TIDE, COMMODORE, LOOKOUT, WARM }
enum { MADE, THROWN, LUMP }

## Name, top of the mattress, width, pattern, ground, ink, second color, verdict.
const KINDS: Array[Array] = [
	["the Cloud", 0.68, 1.6, "plain", "#f4e6ee", "#d8a8c0", "#d86c9c", "You are still going down. It may not have a bottom."],
	["the Plank", 0.5, 1.6, "stripes", "#e8dcc0", "#8a5a3a", "#1f8a86", "Your spine reports for duty."],
	["the Tide", 0.56, 1.6, "waves", "#2a6a9a", "#8fd0e0", "#e2bda4", "High water at a quarter past."],
	["the Commodore", 0.6, 1.5, "checks", "#6a3a62", "#8a5a86", "#f0b040", "It is waiting for orders."],
	["the Lookout", 0.5, 1.0, "stars", "#24306e", "#f0d060", "#d86c9c", "Somebody has written on the slats."],
	["the Regular", 0.6, 1.6, "dots", "#e8b090", "#c05a4a", "#4a2246", "It is exactly right. It is already the shape of you."],
]

@export var kind := 0

var dressed := MADE
var lamp_on := true
var tag := true
var lying := false
## Angles of the Commodore's two halves, in degrees.
var head_up := 12.0
var feet_up := 0.0

var _station: PropStation
var _covers: MeshInstance3D
var _pillows: MeshInstance3D
var _cover_handle: Interactable
var _bulb: OmniLight3D
var _shade: MeshInstance3D
var _lamp_handle: Interactable
var _tag: Node3D
var _look := Vector2(0, 1.25)
var _down := 0.0
var _slosh := Vector2.ZERO
var _slosh_speed := Vector2.ZERO
var _head: Node3D
var _feet: Node3D
var _want := Vector2(12.0, 0.0)
var _motor: AudioStreamPlayer3D
var _massage: AudioStreamPlayer3D
var _shaking := false
var _clock := 0.0
var _blankets: Array[Mesh] = [null, null, null]
var _heads: Array[Mesh] = [null, null, null]


func _ready() -> void:
	remember()
	add_to_group(&"mall_bed")
	if kind == WARM:
		dressed = THROWN
	var top: float = KINDS[kind][1]
	var wide: float = KINDS[kind][2]
	if kind == COMMODORE:
		_make_halves(wide, top)
	_covers = part(null, Vector3.ZERO, _feet if _feet != null else self)
	_pillows = part(null, Vector3.ZERO, _head if _head != null else self)
	for piece: MeshInstance3D in [_covers, _pillows]:
		piece.visibility_range_end = 0.0
	_station = station("Lie down on " + String(KINDS[kind][0]), MOTOR_HINT if kind == COMMODORE else HINT, Vector3(wide * 0.94, 0.2, 1.1), Vector3(0, top + 0.1, -0.5), Vector3(0, top + 0.3, -0.66), Vector3(0, 3, 0))
	_station.position.z = 0.35 # Beside where someone would stand, for the reach of it.
	(_station.get_child(0) as Node3D).position.z = -0.85
	_station.field_of_view = 78.0
	_station.began.connect(_lie_down)
	_station.finished.connect(_get_up)
	_station.pressed.connect(_on_pressed)
	_cover_handle = handle("", Vector3(wide * 0.94, 0.16, 1.0), Vector3(0, top + 0.06, 0.52), _use_covers)
	_make_lamp(wide / 2.0 + 0.38)
	_make_tag(wide, top)
	if kind == LOOKOUT:
		_write_on_slats()
	dress(dressed, false)


func capture() -> Variant:
	return {"dressed": dressed, "lamp": lamp_on, "tag": tag, "head": _want.x, "feet": _want.y}


func restore(state: Variant) -> void:
	dress(int(state.dressed), false)
	switch_lamp(bool(state.lamp), false)
	tag = bool(state.tag)
	_tag.visible = tag
	for node: Node in _tag.find_children("*", "Interactable", true, false):
		(node as Interactable).enabled = tag
	_want = Vector2(state.head, state.feet)
	head_up = _want.x
	feet_up = _want.y
	_bend()


## Makes the bed, throws the covers back, or leaves a shape under them.
func dress(how: int, heard := false) -> void:
	dressed = how
	var spec: Array = KINDS[kind]
	if _blankets[how] == null:
		var paint := Linen.cloth(spec[3], spec[4], spec[5])
		var head := -0.42 if _feet == null else 0.0
		var top: float = spec[1] - (0.0 if _feet == null else spec[1])
		_blankets[how] = Linen.blanket(spec[2], head, 1.0, top, 0.26 if kind != LOOKOUT else 0.12, paint, how != THROWN, 3 + kind, 0.27 if how == LUMP else 0.0)
	_covers.mesh = _blankets[how]
	_set_pillows(THROWN if how == THROWN else MADE)
	_cover_handle.prompt = {MADE: "Turn down the covers", THROWN: "Feel the sheets" if kind == WARM else "Make the bed", LUMP: "Lift the blanket"}[how]
	if heard:
		sound("mall_beds_cloth", Vector3(0, 0.7, 0.4), -4.0, randf_range(0.9, 1.1))


## Neat, tossed about, or (2) with a head on one of them.
func _set_pillows(how: int) -> void:
	if _heads[how] == null:
		_heads[how] = _pile_pillows(how)
	_pillows.mesh = _heads[how]


func switch_lamp(on: bool, heard := false) -> void:
	lamp_on = on
	_bulb.visible = on
	_shade.material_override = Blocks.material("#ffe2b0 r0.9 g1.5" if on else "#b8a890 r0.9")
	_lamp_handle.prompt = "Turn off the lamp" if on else "Turn on the lamp"
	if heard:
		sound("switch", _bulb.position, -8.0)


func _use_covers(_player: Player) -> void:
	match dressed:
		MADE:
			dress(THROWN, true)
		LUMP:
			dress(THROWN, true)
			Captions.say(self, "Two pillows, end to end. Somebody has done this before.")
		THROWN when kind == WARM:
			sound("mall_beds_cloth", Vector3(0, 0.7, 0.4), -14.0, 0.8)
			Captions.say(self, ["Still warm.", "Warmer than a minute ago.", "Still warm. The dent in the pillow is filling in, slowly."].pick_random())
		_:
			dress(MADE, true)


# Lying down.

func _lie_down() -> void:
	lying = true
	_down = 0.0
	_look = Vector2(0, 1.2)
	_slosh_speed = Vector2(0.5, 0.9)
	_set_pillows(2)
	sound({PLANK: "mall_beds_plank", TIDE: "mall_beds_slosh"}.get(kind, "mall_beds_lie"), Vector3(0, 0.6, 0), -3.0)
	Captions.say(self, KINDS[kind][7], 4.0)
	fact("bed_%d" % kind)


func _get_up() -> void:
	lying = false
	_shaking = false
	_massage_off()
	dress(THROWN if dressed == MADE and kind != COMMODORE else dressed)


func _on_pressed(event: InputEvent) -> void:
	var shop := Shop.of(self)
	if shop != null and shop.asleep:
		return
	if event is InputEventMouseMotion:
		var motion := (event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity
		_turn_head(Vector2(-motion.x, -motion.y))
	elif event.is_action_pressed(&"fire"):
		if shop != null and _down > 0.6:
			shop.nap(self)
	elif kind == COMMODORE:
		_remote(Captions.picked(event))


func _turn_head(by: Vector2) -> void:
	_look = Vector2(clampf(_look.x + by.x, -1.35, 1.35), clampf(_look.y + by.y, 0.05, 1.5))
	_slosh_speed += by * 0.7


func _process(delta: float) -> void:
	if kind == COMMODORE:
		_run_motor(delta)
	if not lying:
		return
	_down += delta
	_clock += delta
	var stick := _station.stick()
	if kind != COMMODORE and stick != Vector2.ZERO:
		_turn_head(Vector2(-stick.x, -stick.y) * delta * 1.2)
	var top: float = KINDS[kind][1]
	var side := 0.0 if kind == LOOKOUT else -float(KINDS[kind][2]) * 0.235
	var eye := Vector3(side, top + 0.3, -0.7)
	var tilt := Vector3(_look.y, PI + _look.x, 0)
	match kind:
		CLOUD:
			eye.y -= 0.09 * (1.0 - exp(-_down * 0.7)) + 0.04 * (1.0 - exp(-_down * 0.06))
			tilt.z = sin(_clock * 0.4) * 0.012
		PLANK:
			eye.y += 0.01 * exp(-_down * 6.0) * sin(_down * 40.0)
		TIDE:
			_slosh_speed += -_slosh * 9.0 * delta
			_slosh_speed *= exp(-0.35 * delta)
			_slosh += _slosh_speed * delta
			_slosh = _slosh.limit_length(0.5)
			if _slosh_speed.length() < 0.1:
				_slosh_speed += Vector2(0.12, 0.05)
			eye += Vector3(_slosh.x * 0.09, _slosh.y * 0.09, 0.0)
			tilt.z = _slosh.x * 0.22
			tilt.x += _slosh.y * 0.09
		COMMODORE:
			var up := deg_to_rad(head_up)
			var along := 0.68 + 0.02
			eye = Vector3(side, top + sin(up) * along + cos(up) * 0.3, -cos(up) * along + sin(up) * 0.3)
			tilt.x = clampf(_look.y - up, -0.9, 1.5)
			if _shaking:
				eye += Vector3(sin(_clock * 81.0), sin(_clock * 97.0), 0) * 0.0035
				tilt.z += sin(_clock * 71.0) * 0.003
	_station.aim(global_transform * Transform3D(Basis.from_euler(tilt), eye))


# The Commodore.

func _make_halves(wide: float, top: float) -> void:
	var deep := 0.24
	_head = pivot(Vector3(0, top - deep, 0))
	_feet = pivot(Vector3(0, top - deep, 0))
	rounded(Vector3(wide, deep, 1.0), 0.05, Vector3(0, deep / 2.0, -0.51), "#ece4d4 r0.9", _head)
	rounded(Vector3(wide, deep, 1.0), 0.05, Vector3(0, deep / 2.0, 0.51), "#ece4d4 r0.9", _feet)
	box(Vector3(wide * 0.9, 0.04, 0.9), Vector3(0, -0.03, -0.5), "#2a2c32 r0.4 m0.6", _head)
	box(Vector3(wide * 0.9, 0.04, 0.9), Vector3(0, -0.03, 0.5), "#2a2c32 r0.4 m0.6", _feet)
	_head = pivot(Vector3(0, deep, 0), _head) # The bedding lies on top of each half.
	_feet = pivot(Vector3(0, deep, 0), _feet)
	_motor = loop("loop_mall_beds_motor", Vector3(0, 0.3, 0), -12.0, 9.0)
	_massage = loop("loop_mall_beds_massage", Vector3(0, 0.3, 0), -8.0, 9.0)
	# A remote on a cord, for people who are still standing.
	var remote := pivot(Vector3(-wide / 2.0 - 0.05, 0.44, 0.55))
	remote.rotation = Vector3(0, -PI / 2.0, 0)
	rounded(Vector3(0.07, 0.17, 0.03), 0.012, Vector3.ZERO, "#e2bda4 r0.5", remote)
	for i: int in 4:
		rounded(Vector3(0.018, 0.018, 0.01), 0.004, Vector3(-0.014 + (i % 2) * 0.028, 0.045 - (i / 2) * 0.03, 0.017), ["#d86c9c r0.4", "#1f8a86 r0.4"][i / 2], remote)
	handle("Press the remote", Vector3(0.12, 0.22, 0.08), Vector3.ZERO, func(_player: Player) -> void: _remote((_memory + 1) % 4), remote)
	_bend()


var _memory := 0


func _remote(which: int) -> void:
	if which < 0 or which > 4:
		return
	sound("button", Vector3(-0.8, 0.5, 0.5), -8.0)
	if which == 4:
		_shaking = not _shaking
		if _shaking:
			_massage.play()
			Captions.say(self, "Magic Hands. Like being delivered.")
		else:
			_massage_off()
		return
	_memory = which
	_want = [Vector2(0, 0), Vector2(52, 14), Vector2(26, 30), Vector2(66, 62)][which]
	Captions.say(self, ["Flat.", "Television. There is no television.", "Weightless, says the leaflet.", "Memory four belongs to somebody shorter."][which])


func _massage_off() -> void:
	if _massage != null:
		_massage.stop()
	_shaking = false


func _run_motor(delta: float) -> void:
	if lying:
		var stick := _station.stick()
		_want.x = clampf(_want.x - stick.y * delta * 24.0, 0.0, 66.0)
		_want.y = clampf(_want.y + stick.x * delta * 24.0, 0.0, 62.0)
	if absf(head_up - _want.x) + absf(feet_up - _want.y) < 0.01:
		if _motor.playing:
			_motor.stop()
		return
	if not _motor.playing:
		_motor.play()
	head_up = move_toward(head_up, _want.x, delta * 17.0)
	feet_up = move_toward(feet_up, _want.y, delta * 17.0)
	_bend()


func _bend() -> void:
	if _head == null:
		return
	(_head.get_parent() as Node3D).rotation.x = deg_to_rad(head_up)
	(_feet.get_parent() as Node3D).rotation.x = -deg_to_rad(feet_up)


# Making things.

func _pile_pillows(how: int) -> ArrayMesh:
	var spec: Array = KINDS[kind]
	var top: float = spec[1] if _head == null else 0.0
	var wide: float = spec[2]
	var plain := SurfaceTool.new()
	plain.begin(Mesh.PRIMITIVE_TRIANGLES)
	var messy := how == THROWN
	var used := how == 2
	var white := Linen.cloth("plain", "#f6f0e6", "#e8ddd0")
	var sides: Array[float] = [-1.0, 1.0]
	if kind == LOOKOUT:
		sides = [0.0]
	for side: float in sides:
		var turn := Basis.from_euler(Vector3(0.12, side * (0.05 if not messy else 0.4) + (0.25 if messy else 0.0), 0))
		Linen.pillow(Vector3(0.68, 0.17, 0.44), white, 0.09 if how > 0 and side <= 0.0 else 0.0, plain, Transform3D(turn, Vector3(side * wide * 0.235, top + 0.0, -0.72)))
	plain.set_material(white)
	var mesh := plain.commit()
	if kind == PLANK:
		return mesh
	var bright := SurfaceTool.new()
	bright.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tint := Linen.cloth("plain", spec[6], Color(String(spec[6])).lightened(0.25).to_html(false))
	var lean := Basis.from_euler(Vector3(0.95, 0, 0) if how == 0 else Vector3(0.1, 1.1, 0))
	var at := Vector3(0.0, top + 0.1, -0.46) if how == 0 else Vector3(wide * 0.3, top + 0.03, 0.1 if messy else -0.2)
	if used and kind == LOOKOUT:
		at = Vector3(0.28, top + 0.03, 0.72)
	Linen.pillow(Vector3(0.44, 0.14, 0.34), tint, 0.0, bright, Transform3D(lean, at))
	bright.set_material(tint)
	return bright.commit(mesh)


func _make_lamp(x: float) -> void:
	if kind == LOOKOUT:
		x += 0.05
	var at := Vector3(x, 0.55, -0.82)
	lathe([Vector2(0.0, 0.0), Vector2(0.075, 0.0), Vector2(0.08, 0.015), Vector2(0.03, 0.04), Vector2(0.055, 0.11), Vector2(0.06, 0.16), Vector2(0.02, 0.23), Vector2(0.01, 0.3), Vector2(0.0, 0.3)], at, "%s r0.3" % KINDS[kind][6])
	_shade = lathe([Vector2(0.15, 0.24), Vector2(0.09, 0.44), Vector2(0.088, 0.44), Vector2(0.148, 0.24)], at, "#ffe2b0 r0.9 g1.5")
	_bulb = lamp(at + Vector3(0, 0.36, 0.06), Color("ffc890"), 0.9, 3.4)
	_lamp_handle = handle("", Vector3(0.3, 0.46, 0.3), at + Vector3(0, 0.24, 0), func(_player: Player) -> void: switch_lamp(not lamp_on, true))
	switch_lamp(true)


func _make_tag(wide: float, top: float) -> void:
	_tag = pivot(Vector3(wide / 2.0 + 0.045, top - 0.2, 0.86 if kind != LOOKOUT else 0.7))
	_tag.rotation.y = PI / 2.0
	box(Vector3(0.09, 0.12, 0.003), Vector3.ZERO, "#f4f0e4 r0.9", _tag)
	words("DO NOT\nREMOVE", 0.018, Vector3(0, 0.02, 0.003), Color("a02020"), "bold", _tag).visibility_range_end = 5.0
	words("under penalty\nof law", 0.011, Vector3(0, -0.032, 0.003), Color("303030"), "sign", _tag).visibility_range_end = 5.0
	handle("Tear off the tag", Vector3(0.13, 0.16, 0.07), Vector3.ZERO, _tear, _tag)


## What there is to read from the lower bunk.
func _write_on_slats() -> void:
	for line: Array in [["if you can read this\nyou are still awake", 0.05, Vector3(0.02, 1.415, -0.1)], ["so was I", 0.04, Vector3(-0.2, 1.415, 0.24)], ["night 4,812", 0.035, Vector3(0.22, 1.415, -0.48)]]:
		var label := words(line[0], line[1], line[2], Color("30405a"), "hand")
		label.rotation = Vector3(PI / 2.0, PI, 0)
		label.visibility_range_end = 5.0
	var random := RandomNumberGenerator.new()
	random.seed = 6
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 16: # Stars that glow for a while after the light goes.
		var star := PackedVector2Array()
		for j: int in 10:
			star.append(Vector2.from_angle(PI * j / 5.0) * (0.026 if j % 2 == 0 else 0.012))
		tool.append_from(Shapes.prism(star, 0.003, null), 0, Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.BACK, random.randf() * TAU), Vector3(random.randf_range(-0.42, 0.42), 1.415, random.randf_range(-0.85, 0.85))))
	tool.set_material(Blocks.material("#c8ff9a g0.9"))
	part(tool.commit(), Vector3.ZERO)


func _tear(_player: Player) -> void:
	if not tag:
		return
	tag = false
	sound("mall_beds_rip", _tag.position, -4.0)
	_tag.hide()
	for node: Node in _tag.find_children("*", "Interactable", true, false):
		(node as Interactable).enabled = false
	var shop := Shop.of(self)
	if shop == null:
		return
	shop.tear(kind)
	var count := 0
	for i: int in 6:
		count += (int(shop.torn) >> i) & 1
	Captions.say(self, ["You feel nothing. Is that how it starts?", "That is two.", "Three. Nobody is stopping you.", "Four. There is no going back.", "Five. You are known to the authorities.", "All of them. Every one."][count - 1])
