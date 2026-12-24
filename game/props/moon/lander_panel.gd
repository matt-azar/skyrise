class_name MoonLanderPanel
extends Node3D
## Katydid's instruments, between her two windows. The origin is the middle of the panel,
## and +Z faces the pilot. Feet and seconds, as everything was in 1969.

const ART := "res://art/textures/moon_lander/"
const FEET := 3.28084
const ALT_K := 40.0 # These four as in tools/assets/moon_lander.py
const RATE_K := 4.0
const TAPE := 260.0
const PAD := 130.0
const SLOT := Vector2(0.075, 0.25)
const SHOWN := 300.0 # Dots of tape behind the slot.
const INK := Color("e9e6d8")
const GREEN := Color("9cf0a4")
const FRAME := "#17191a r0.5"

var _tapes: Array[StandardMaterial3D] = []
var _tall: Array[float] = []
var _ball: MeshInstance3D
var _needles: Array[Node3D] = []
var _cross: Array[Node3D] = []
var _lamps: Dictionary[StringName, StandardMaterial3D] = {}
var _screen: Label3D
var _clock: Label3D
var _mode: Label3D
var _paper: Label3D
var _faces: Texture2D
var _wait := 0.0
var _shown := Vector4.ZERO # Altitude, rate, and the two speeds, as the needles have them.


func build() -> void:
	_faces = load(ART + "dials.png")
	_lamp(&"contact", "CONTACT", Vector3(-0.245, 0.535, 0.012), Vector2(0.15, 0.05), Color("ffd27a"))
	_lamp(&"fuel", "FUEL LOW", Vector3(-0.115, 0.535, 0.012), Vector2(0.09, 0.05), Color("ff7a2a"))
	_lamp(&"alarm", "ALARM", Vector3(-0.015, 0.535, 0.012), Vector2(0.09, 0.05), Color("ff5a30"))
	_lamp(&"tilt", "TILT", Vector3(0.085, 0.535, 0.012), Vector2(0.09, 0.05), Color("ffb040"))
	_lamp(&"sink", "SINK RATE", Vector3(0.185, 0.535, 0.012), Vector2(0.09, 0.05), Color("ffb040"))
	_lamp(&"edge", "LIMIT", Vector3(0.285, 0.535, 0.012), Vector2(0.09, 0.05), Color("ffb040"))
	_tape("tape_altitude", "ALT FEET", Vector3(-0.275, 0.33, 0.006))
	_tape("tape_rate", "FT/SEC", Vector3(-0.175, 0.33, 0.006))
	_make_ball(Vector3(0.0, 0.345, 0.0))
	_dial(3, Vector3(0.235, 0.345, 0.008), 0.18)
	for i: int in 2:
		var bar := Node3D.new()
		bar.position = Vector3(0.235, 0.345, 0.012 + i * 0.003)
		add_child(bar)
		_cross.append(bar)
		_box(Vector3(0.0045, 0.15, 0.002) if i == 0 else Vector3(0.15, 0.0045, 0.002), Vector3.ZERO, "#f2efe2 r0.5 g0.5", bar)
	for i: int in 3:
		var spot := Vector3(-0.225 + i * 0.225, 0.075, 0.008)
		_dial(i, spot, 0.195)
		var hub := Node3D.new()
		hub.position = spot + Vector3(0, 0, 0.006)
		add_child(hub)
		_box(Vector3(0.007, 0.082, 0.003), Vector3(0, 0.032, 0), ("#ff8a3a" if i == 2 else "#f2efe2") + " r0.5 g0.5", hub)
		var cap := CylinderMesh.new()
		cap.top_radius = 0.011
		cap.bottom_radius = 0.013
		cap.height = 0.008
		cap.radial_segments = 14
		cap.material = Blocks.material(FRAME)
		_mesh(cap, Vector3(0, 0, 0.003), hub).rotation.x = PI / 2.0
		_needles.append(hub)
	# The computer: a green window and its keys
	_box(Vector3(0.38, 0.19, 0.03), Vector3(-0.135, -0.145, 0.0), "#8fa392 r0.5")
	_box(Vector3(0.21, 0.155, 0.006), Vector3(-0.205, -0.145, 0.016), "#0a120c r0.2")
	_screen = _words("", 0.0205, Vector3(-0.302, -0.145, 0.021), GREEN, "terminal")
	_screen.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_screen.line_spacing = 4.0
	var keys := MultiMesh.new()
	keys.transform_format = MultiMesh.TRANSFORM_3D
	var key := BoxMesh.new()
	key.size = Vector3(0.026, 0.022, 0.012)
	key.material = Blocks.material("#e4e6df r0.5")
	keys.mesh = key
	keys.instance_count = 15
	for i: int in 15:
		keys.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(-0.072 + (i % 3) * 0.045, -0.086 - (i / 3) * 0.029, 0.018)))
	var many := MultiMeshInstance3D.new()
	many.multimesh = keys
	add_child(many)
	_box(Vector3(0.2, 0.055, 0.02), Vector3(0.205, -0.085, 0.0), "#0a120c r0.2")
	_clock = _words("0:00:00", 0.034, Vector3(0.205, -0.086, 0.012), Color("ffcf8a"), "terminal")
	_words("SINCE LIFTOFF", 0.013, Vector3(0.205, -0.122, 0.006), INK, "sign")
	_mode = _words("HOVER ASSIST", 0.022, Vector3(0.205, -0.165, 0.008), GREEN, "sign")
	# The alarm label, and the landing log on its clip
	_box(Vector3(0.24, 0.03, 0.002), Vector3(0.205, -0.212, 0.004), "#d8b23a r0.6")
	_words("ALARM 1201 OR 1202: CONTINUE LANDING", 0.0112, Vector3(0.205, -0.212, 0.007), Color("1d1c18"), "typed")
	_box(Vector3(0.64, 0.335, 0.004), Vector3(0, -0.42, 0.004), "#e8e2d0 r0.9")
	_box(Vector3(0.12, 0.03, 0.02), Vector3(0, -0.258, 0.008), "#aab0b2 r0.35 m0.6")
	_paper = _words("", 0.0245, Vector3(-0.305, -0.425, 0.008), Color("23262a"), "terminal")
	_paper.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_paper.line_spacing = 3.0


## Everything a pilot wants to know. `about` has "seconds", "contact", "alarm", "program",
## "pad" (a name), "off" (to the pad, seen from above, in the pilot's own directions).
func refresh(flight: MoonLanderFlight, about: Dictionary, delta: float) -> void:
	var felt := flight.felt() * FEET
	var above := maxf(flight.height(), 0.0) * FEET
	var now := Vector4(above, felt.y, felt.x, felt.z)
	_shown = now if delta < 0.0 else _shown.lerp(now, 1.0 - exp(-9.0 * delta))
	_slide(0, log(1.0 + _shown.x / ALT_K))
	_slide(1, signf(_shown.y) * log(1.0 + absf(_shown.y) / RATE_K) + log(1.0 + 100.0 / RATE_K))
	_ball.basis = Basis(Vector3.BACK, flight.lean.y) * Basis(Vector3.RIGHT, -flight.lean.x) * Basis(Vector3.UP, flight.yaw)
	_cross[0].position.x = 0.235 + clampf(_shown.z / 20.0, -1.0, 1.0) * 0.0735
	_cross[1].position.y = 0.345 + clampf(_shown.w / 20.0, -1.0, 1.0) * 0.0735
	_point(_needles[0], flight.fuel / 100.0)
	_point(_needles[1], flight.throttle if flight.engine else 0.0)
	var off: Vector2 = about.off
	_needles[2].rotation.z = -atan2(off.x, off.y)
	_light(&"contact", about.contact)
	_light(&"alarm", about.alarm and fmod(Time.get_ticks_msec() / 1000.0, 0.5) < 0.32)
	_light(&"fuel", flight.fuel < MoonLanderFlight.LOW)
	_light(&"tilt", flight.lean.length() > MoonLanderFlight.TILT * 1.1)
	_light(&"sink", flight.engine and flight.speed.y < -MoonLanderFlight.safe_sink(flight.height()) * 1.5 - 0.4)
	_light(&"edge", flight.at_edge)
	_wait -= maxf(delta, 0.0)
	if _wait > 0.0 and delta >= 0.0:
		return
	_wait = 0.2
	var flat := Vector2(felt.x, felt.z).length()
	var angle := "--"
	if flight.speed.y < -0.3 and felt.z > 0.3:
		angle = "%02d" % roundi(rad_to_deg(atan2(-felt.y, felt.z) + flight.lean.x))
	_screen.text = "PROG %s\nALT   %5d FT\nPAD   %5d FT\nSPEED %5d\nGRID     %s" % [about.program, roundi(above), roundi(off.length() * FEET), roundi(flat), angle]
	var seconds := int(about.seconds)
	_clock.text = "%d:%02d:%02d" % [seconds / 3600, seconds / 60 % 60, seconds % 60]
	_mode.text = "HOVER ASSIST" if flight.assist else "BY HAND"
	_mode.modulate = GREEN if flight.assist else Color("ffb040")


func write_log(lines: PackedStringArray) -> void:
	_paper.text = "\n".join(lines)


func _point(needle: Node3D, share: float) -> void:
	needle.rotation.z = deg_to_rad(135.0 - 270.0 * clampf(share, 0.0, 1.0))


func _slide(which: int, along: float) -> void:
	# The middle of the slot shows this height of the picture.
	var middle := (_tall[which] - PAD - along * TAPE) / _tall[which]
	_tapes[which].uv1_offset.y = middle - SHOWN / _tall[which] / 2.0


func _tape(picture: String, title: String, at: Vector3) -> void:
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.albedo_texture = load(ART + picture + ".png")
	look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	look.albedo_color = Color(0.72, 0.71, 0.66)
	look.texture_repeat = false
	var tall := float(look.albedo_texture.get_height())
	look.uv1_scale = Vector3(1, SHOWN / tall, 1)
	_tapes.append(look)
	_tall.append(tall)
	var quad := QuadMesh.new()
	quad.size = SLOT
	quad.material = look
	_mesh(quad, at)
	for s: float in [-1.0, 1.0]:
		_box(Vector3(0.008, SLOT.y + 0.016, 0.016), at + Vector3(s * (SLOT.x / 2.0 + 0.002), 0, 0), FRAME)
		_box(Vector3(SLOT.x + 0.012, 0.008, 0.016), at + Vector3(0, s * (SLOT.y / 2.0 + 0.002), 0), FRAME)
	_box(Vector3(SLOT.x, 0.0025, 0.002), at + Vector3(0, 0, 0.004), "#ff7a2a r0.5 g1")
	_words(title, 0.013, at + Vector3(0, -SLOT.y / 2.0 - 0.016, 0), INK, "sign")


func _make_ball(at: Vector3) -> void:
	var globe := SphereMesh.new()
	globe.radius = 0.082
	globe.height = 0.164
	globe.radial_segments = 40
	globe.rings = 20
	var look := StandardMaterial3D.new()
	look.albedo_texture = load(ART + "attitude.png")
	look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	look.roughness = 0.6
	look.emission_enabled = true
	look.emission_texture = look.albedo_texture
	look.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	look.emission = Color(0.45, 0.45, 0.42)
	globe.material = look
	_ball = _mesh(globe, at + Vector3(0, 0, -0.045))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.075
	ring.outer_radius = 0.098
	ring.rings = 32
	ring.ring_segments = 10
	ring.material = Blocks.material(FRAME)
	_mesh(ring, at + Vector3(0, 0, 0.016)).rotation.x = PI / 2.0
	for s: float in [-1.0, 1.0]: # Her own wings, which stay still
		_box(Vector3(0.03, 0.004, 0.002), at + Vector3(s * 0.04, 0, 0.040), "#ff7a2a r0.5 g1")
	_box(Vector3(0.006, 0.006, 0.002), at + Vector3(0, 0, 0.040), "#ff7a2a r0.5 g1")


func _dial(which: int, at: Vector3, wide: float) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(wide, wide)
	var look := StandardMaterial3D.new()
	look.albedo_texture = _faces
	look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	look.uv1_scale = Vector3(0.25, 1, 1)
	look.uv1_offset = Vector3(which * 0.25, 0, 0)
	look.roughness = 0.4
	look.emission_enabled = true
	look.emission_texture = _faces
	look.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	look.emission = Color(0.55, 0.52, 0.44)
	quad.material = look
	_mesh(quad, at)


func _lamp(id: StringName, title: String, at: Vector3, size: Vector2, color: Color) -> void:
	var look := StandardMaterial3D.new()
	look.albedo_color = Color(0.09, 0.085, 0.08)
	look.emission = color
	look.roughness = 0.3
	_lamps[id] = look
	var plate := BoxMesh.new()
	plate.size = Vector3(size.x - 0.008, size.y, 0.012)
	plate.material = look
	_mesh(plate, at - Vector3(0, 0, 0.004))
	_words(title, 0.014 if size.x < 0.1 else 0.02, at + Vector3(0, 0, 0.004), Color("c9c4b4"), "sign").name = "Lamp" + String(id).capitalize()


func is_lit(id: StringName) -> bool:
	return _lamps[id].emission_enabled


func _light(id: StringName, on: bool) -> void:
	if _lamps[id].emission_enabled == on:
		return
	_lamps[id].emission_enabled = on
	_lamps[id].emission_energy_multiplier = 1.3
	(get_node(NodePath("Lamp" + String(id).capitalize())) as Label3D).modulate = Color("201a10") if on else Color("c9c4b4")


func _words(text: String, height: float, at: Vector3, color: Color, font: String) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 48
	label.pixel_size = height / 48.0
	label.outline_size = 0
	label.modulate = color
	label.position = at
	label.font = Lettering.font(font)
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	add_child(label)
	return label


func _box(size: Vector3, at: Vector3, material: String, parent: Node3D = self) -> MeshInstance3D:
	return _mesh(Blocks.box_mesh(size, material), at, parent)


func _mesh(mesh: Mesh, at: Vector3, parent: Node3D = self) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = mesh
	made.position = at
	parent.add_child(made)
	return made
