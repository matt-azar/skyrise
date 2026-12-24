class_name MoonSurfaceHill
extends Prop
## Seven folding chairs on Supper Hill, facing the Earth. Six belong to somebody.
## Sit in the seventh for a little while and the sun goes down, the stars wheel, the Earth
## sets, and in the dark she rises again. Standing up brings everything back.
##
## Nothing here is lasting but the footprints: `_exit_tree`, `stop` and the end all go through `_set_sky`.

signal ended

const WAIT := 7.0 # Seconds in the chair before it begins.
const LONG := 94.0
const RISES := 39.0 # When she begins to come up, still behind the hills.
const BACK := 3.5 # Seconds to put things right after standing up.
const RADIUS := 8.0
const APART := 6.9 # Degrees from one chair to the next.
const USUAL := 0.065 # As in sky.gdshader
const GRAND := 0.150
const HEIGHT := 9.82 # Degrees the Earth usually stands above level.
const EAST := 5.83 # Degrees she stands east of south.
const AMBIENT := 0.3 # As in MoonBase
## Everything the sky and land are, on an ordinary day.
const DAY: Dictionary[String, float] = {
	"dusk": -100000.0, "sun": 1.0, "low": 0.0, "high": HEIGHT, "size": USUAL, "full": 0.0,
	"turn": 0.0, "wheel": 0.0, "blue": 0.0, "stars": 0.0,
}
const LINES: Array[Array] = [[45.0, "here"], [53.5, "all"], [59.5, "hush"], [70.0, "glad"], [88.0, "supper"]]
const WEB: Array[Array] = [
	["#3f6f5a r0.8", "#e8e2d0 r0.8"], ["#c89a34 r0.8", "#e8e2d0 r0.8"], ["#6a7076 r0.8", "#c9cdd0 r0.8"], ["#d2571e r0.8", "#e8e2d0 r0.8"],
	["#6f7a3a r0.8", "#e8e2d0 r0.8"], ["#a84e2a r0.8", "#c89a34 r0.8"], ["#e8e2d0 r0.8", "#d2571e r0.8"],
]
const NAMES: Array[String] = ["BRANDYWINE", "CALLOWAY", "POKORNY", "SORRELL", "ACHTERBERG", "LAMB", "IVY"]
const SILVER := "#b9bec0 r0.3 m0.6"

var time := -1.0 ## Seconds into the Earthrise, or -1.
var seats: Array[Seat] = []
var card: Document

var _now: Dictionary[String, float] = DAY.duplicate()
var _waited := 0.0
var _spoken := 0
var _back: Tween
var _earthlight: DirectionalLight3D
var _music: AudioStreamPlayer
var _hiss: AudioStreamPlayer
var _voice: Voice
var _lands: Array[ShaderMaterial] = []
var _lid: Node3D
var _is_open := false
var _radio_lamp: MeshInstance3D
var _radio_on := false


## Where a chair stands, from the middle of the row on the ground. 6 is the last.
static func chair_at(i: int) -> Vector3:
	var a := deg_to_rad((i - 3) * APART)
	return Vector3(RADIUS * sin(a), 0, RADIUS * (1.0 - cos(a)))


func _ready() -> void:
	for i: int in 7:
		_chair(i)
	_supper()
	_radio()
	_earthlight = DirectionalLight3D.new()
	_earthlight.name = "Earthlight"
	_earthlight.light_color = Color(0.50, 0.66, 1.0)
	_earthlight.light_energy = 0.0
	_earthlight.light_cull_mask = City.OUTDOORS
	_earthlight.light_bake_mode = Light3D.BAKE_DISABLED
	_earthlight.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_earthlight.visible = false
	add_child(_earthlight)
	_music = MoonSurfaceKit.over_radio(self, "moon_surface_earthrise", -7.0)
	_hiss = MoonSurfaceKit.over_radio(self, "loop_moon_surface_radio", -20.0)
	_voice = Voice.add_to(self, Vector3(0, 1.0, 1.2))
	_voice.earshot = 14.0
	remember()
	MoonSurfaceKit.arrive(self, 7.0, func() -> void: MoonBase.enter(self, "hill"))
	MoonBase.outdoors(self)
	set_process(false)


func _chair(i: int) -> void:
	var at := chair_at(i)
	at.y = MoonSurfaceKit.ground(self, at.x, at.z)
	var holder := pivot(at)
	holder.rotation.y = -deg_to_rad((i - 3) * APART)
	var shape := MoonSurfaceShape.new()
	MoonSurfaceKit.folding_chair(shape, WEB[i][0], WEB[i][1])
	shape.box(Vector3(0.36, 0.075, 0.006), Vector3(0, 0.84, -0.354), "#e8e2d0 r0.9", Vector3(-17, 0, 0))
	match i: # What each of them left. It lies on the arms, the back and the ground, so anyone can sit.
		0: # A blanket, folded square, and an order book
			shape.rounded(Vector3(0.5, 0.05, 0.13), 0.02, Vector3(0, 0.93, -0.37), "#39465a r0.95")
			shape.rounded(Vector3(0.5, 0.36, 0.035), 0.015, Vector3(0, 0.75, -0.42), "#39465a r0.95", Vector3(-10, 0, 0))
			shape.box(Vector3(0.5, 0.03, 0.037), Vector3(0, 0.66, -0.437), "#d8d2c0 r0.95", Vector3(-10, 0, 0))
			shape.rounded(Vector3(0.13, 0.02, 0.18), 0.006, Vector3(0.42, 0.01, 0.1), "#26302b r0.7", Vector3(0, 20, 0))
		1: # A hammer, and one more sample
			shape.tube([Vector3(0.42, 0.02, 0.25), Vector3(0.47, 0.03, -0.06)], 0.014, "#8a5a34 r0.7")
			shape.rounded(Vector3(0.15, 0.035, 0.03), 0.01, Vector3(0.47, 0.035, -0.07), SILVER, Vector3(0, 8, 0))
			shape.ball(Vector3(0.14, 0.1, 0.12), Vector3(-0.42, 0.05, 0.1), "#5b5852 r1", Vector3(0, 30, 10), 7)
			shape.ball(Vector3(0.08, 0.06, 0.07), Vector3(-0.44, 0.03, 0.24), "#77736b r1", Vector3(20, 0, 10), 6)
		2: # The leg he mended, and tape
			shape.cylinder(0.02, 0.09, Vector3(0.27, 0.19, 0.06), "#d9d9d2 r0.6", Vector3(-47, 0, 0))
			shape.lathe([Vector2(0.035, -0.02), Vector2(0.06, -0.02), Vector2(0.06, 0.02), Vector2(0.035, 0.02)], Vector3(0.29, 0.69, 0.05), "#d9d9d2 r0.5")
			shape.rounded(Vector3(0.36, 0.17, 0.18), 0.02, Vector3(-0.52, 0.085, 0), "#4f6256 r0.5")
			shape.tube([Vector3(-0.62, 0.17, 0), Vector3(-0.6, 0.22, 0), Vector3(-0.44, 0.22, 0), Vector3(-0.42, 0.17, 0)], 0.01, SILVER)
		3: # Headphones over the back
			shape.tube([Vector3(0.12, 0.8, -0.27), Vector3(0.13, 0.95, -0.34), Vector3(0.16, 0.97, -0.38), Vector3(0.19, 0.95, -0.41), Vector3(0.2, 0.78, -0.42)], 0.01, "#26292b r0.6")
			shape.cylinder(0.045, 0.03, Vector3(0.12, 0.78, -0.255), "#26292b r0.6", Vector3(73, 0, 0))
		4: # Lettuce, in a pot. It came too
			shape.lathe([Vector2(0.055, 0), Vector2(0.08, 0.13), Vector2(0.09, 0.13), Vector2(0.09, 0.15), Vector2(0, 0.14)], Vector3(0.45, 0, 0.12), "#b4562c r0.9")
			for k: int in 9:
				var a := TAU * k / 9.0
				shape.ball(Vector3(0.13, 0.035, 0.1), Vector3(0.45 + sin(a) * 0.055, 0.17 + 0.015 * (k % 3), 0.12 + cos(a) * 0.055), "#7fae3e r0.8" if k % 2 == 0 else "#9cc552 r0.8", Vector3(-35 * cos(a), 0, 35 * sin(a)), 8)
		5: # Golf balls and one glove
			for k: int in 3:
				shape.ball(Vector3.ONE * 0.043, Vector3(0.36 + 0.07 * k, 0.021, 0.2 - 0.05 * (k % 2)), "#f2f2ea r0.4", Vector3.ZERO, 10)
			shape.rounded(Vector3(0.1, 0.03, 0.13), 0.012, Vector3(0.28, 0.685, 0.08), "#e6e2d6 r0.9")
			for k: int in 4:
				shape.rounded(Vector3(0.02, 0.022, 0.08), 0.009, Vector3(0.245 + 0.024 * k, 0.685, 0.17), "#d2571e r0.9", Vector3(0, (k - 1.5) * -6, 0))
	MoonSurfaceKit.show_mesh(self, shape.finish(MoonSurfaceKit.paint(false, 0.12)), Vector3.ZERO, holder)
	var named := MoonSurfaceKit.lettering(self, NAMES[i], 0.062, Vector3(0, 0.841, -0.3585), Color("26302b"), "sign", holder)
	named.rotation_degrees = Vector3(17, 180, 0)
	var seat := MoonSurfaceKit.seat(self, at + holder.basis * Vector3(0, 0.455, 0.02), holder.rotation.y)
	seat.name = "Seat%d" % (i + 1)
	seats.append(seat)
	if i == 6:
		seat.prompt = "Sit in the seventh chair"
		seat.used.connect(func(_who: Player) -> void:
			_waited = 0.0
			set_process(true))
		card = Document.new()
		card.name = "Card"
		card.text = "moon_surface/ivy"
		card.lying = false
		card.position = at + holder.basis * Vector3(0, 0.62, -0.215)
		card.rotation = Vector3(deg_to_rad(-17), holder.rotation.y, 0)
		add_child(card)


## Blankets, a hamper that opens and thermoses, in front of the row.
func _supper() -> void:
	var shape := MoonSurfaceShape.new()
	var at := func(x: float, z: float) -> Vector3: return Vector3(x, MoonSurfaceKit.ground(self, x, z), z)
	for i: int in 4: # A checked blanket, spread out
		for k: int in 4:
			var spot: Vector3 = at.call(-0.6 + 0.4 * i, 1.75 + 0.36 * k)
			shape.box(Vector3(0.4, 0.014, 0.36), spot + Vector3(0, 0.012, 0), ["#a8402a r0.95", "#c9745a r0.95", "#e8e2d0 r0.95"][(i % 2) + (k % 2)])
	var hamper: Vector3 = at.call(-0.25, 2.2)
	hamper.y += 0.02
	const WICKER := "#b08a5c r0.85"
	const DARKER := "#8a673e r0.9"
	for side: float in [-1.0, 1.0]:
		shape.box(Vector3(0.62, 0.28, 0.02), hamper + Vector3(0, 0.14, side * 0.2), WICKER)
		shape.box(Vector3(0.02, 0.28, 0.4), hamper + Vector3(side * 0.31, 0.14, 0), WICKER)
		for k: int in 5:
			shape.box(Vector3(0.65, 0.016, 0.03), hamper + Vector3(0, 0.03 + 0.055 * k, side * 0.202), DARKER)
			shape.box(Vector3(0.03, 0.016, 0.43), hamper + Vector3(side * 0.312, 0.03 + 0.055 * k, 0), DARKER)
	shape.box(Vector3(0.6, 0.02, 0.38), hamper + Vector3(0, 0.05, 0), "#e8e2d0 r0.95")
	for k: int in 7: # Seven cups
		shape.lathe([Vector2(0.03, 0), Vector2(0.036, 0.07), Vector2(0.031, 0.07), Vector2(0.026, 0.01), Vector2(0, 0.01)], hamper + Vector3(-0.22 + 0.085 * (k % 4) + 0.04 * (k / 4), 0.06, -0.09 + 0.1 * (k / 4)), "#d2571e r0.4" if k == 6 else "#e8e8e0 r0.4", Vector3.ZERO, 12)
	for k: int in 3:
		shape.rounded(Vector3(0.13, 0.07, 0.11), 0.02, hamper + Vector3(0.2, 0.1, -0.11 + 0.115 * k), "#d8d4c4 r0.6")
	for thermos: Vector3 in [Vector3(0.36, 0, 1.95), Vector3(0.5, 0, 2.12), Vector3(-2.25, 0, 1.45)]:
		var foot: Vector3 = at.call(thermos.x, thermos.z)
		shape.lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.052, 0.03), Vector2(0.052, 0.24), Vector2(0.04, 0.27), Vector2(0.04, 0.29), Vector2(0.043, 0.29), Vector2(0.038, 0.35), Vector2(0, 0.355)], foot, "#8fa392 r0.45", Vector3.ZERO, 16)
		shape.cylinder(0.0535, 0.05, foot + Vector3(0, 0.16, 0), "#e8e2d0 r0.6")
		shape.lathe([Vector2(0.041, 0.285), Vector2(0.0445, 0.285), Vector2(0.039, 0.352), Vector2(0, 0.357)], foot, "#d2571e r0.4", Vector3.ZERO, 16)
	MoonSurfaceKit.show_mesh(self, shape.finish(MoonSurfaceKit.paint(false, 0.12)))
	_lid = pivot(hamper + Vector3(0, 0.285, -0.21))
	var lid := MoonSurfaceShape.new()
	lid.box(Vector3(0.66, 0.025, 0.44), Vector3(0, 0.0125, 0.215), WICKER)
	for k: int in 6:
		lid.box(Vector3(0.67, 0.012, 0.03), Vector3(0, 0.028, 0.03 + 0.076 * k), DARKER)
	lid.tube([Vector3(-0.09, 0.02, 0.43), Vector3(-0.07, 0.02, 0.47), Vector3(0.07, 0.02, 0.47), Vector3(0.09, 0.02, 0.43)], 0.012, "#5c3d28 r0.6")
	MoonSurfaceKit.show_mesh(self, lid.finish(MoonSurfaceKit.paint()), Vector3.ZERO, _lid)
	var open_it := handle("Open the hamper", Vector3(0.7, 0.36, 0.5), hamper + Vector3(0, 0.18, 0), func(_who: Player) -> void: pass)
	open_it.used.connect(func(_who: Player) -> void:
		_is_open = not _is_open
		open_it.prompt = "Close the hamper" if _is_open else "Open the hamper"
		create_tween().tween_property(_lid, ^"rotation:x", deg_to_rad(-104 if _is_open else 0), 0.7).set_trans(Tween.TRANS_SINE)
		sound("moon_surface_lid", hamper, -8.0))
	Blocks.add_shape(self, "Hamper", Vector3(0.66, 0.3, 0.44), hamper + Vector3(0, 0.15, 0))


func _radio() -> void:
	var foot := Vector3(0.95, MoonSurfaceKit.ground(self, 0.95, 1.35), 1.35)
	var set_at := pivot(foot)
	set_at.rotation.y = 0.5 + PI # Its face to the chairs
	var shape := MoonSurfaceShape.new()
	shape.rounded(Vector3(0.34, 0.2, 0.1), 0.02, Vector3(0, 0.1, 0), "#8fa392 r0.5")
	shape.rounded(Vector3(0.16, 0.13, 0.012), 0.005, Vector3(-0.07, 0.095, 0.051), "#c9cdd0 r0.4 m0.4")
	for k: int in 6:
		shape.box(Vector3(0.14, 0.006, 0.006), Vector3(-0.07, 0.05 + 0.018 * k, 0.058), "#26292b r0.6")
	shape.box(Vector3(0.11, 0.04, 0.006), Vector3(0.09, 0.14, 0.05), "#f0e6c0 r0.4 g0.15")
	for x: float in [0.055, 0.125]:
		shape.cylinder(0.02, 0.02, Vector3(x, 0.07, 0.056), "#26292b r0.4", Vector3(90, 0, 0))
	shape.tube([Vector3(-0.14, 0.2, 0), Vector3(-0.13, 0.25, 0), Vector3(0.13, 0.25, 0), Vector3(0.14, 0.2, 0)], 0.009, SILVER)
	shape.tube([Vector3(0.15, 0.19, -0.02), Vector3(0.33, 0.78, -0.05)], 0.004, SILVER, 5)
	MoonSurfaceKit.show_mesh(self, shape.finish(MoonSurfaceKit.paint()), Vector3.ZERO, set_at)
	_radio_lamp = ball(0.007, Vector3(0.09, 0.105, 0.052), "#ff5a28 r0.3 g3", set_at)
	_radio_lamp.hide()
	handle("Turn the radio on or off", Vector3(0.4, 0.32, 0.22), Vector3(0, 0.15, 0), func(_who: Player) -> void: _play_radio(not _radio_on), set_at)


func _play_radio(on: bool) -> void:
	_radio_on = on
	_radio_lamp.visible = on
	sound("click", Vector3(0.95, 0.1, 1.35))
	if on:
		_hiss.play()
	else:
		_hiss.stop()


# The Earthrise


func _process(delta: float) -> void:
	var sitter := seats[6].sitter
	if sitter == null:
		stop()
		return
	if time < 0.0:
		_waited += delta
		if _waited >= WAIT:
			_begin()
		return
	if time < RISES and time + delta >= RISES:
		_music.volume_db = -7.0
		_music.play()
	time += delta
	_set_sky(moment(time))
	if _spoken < LINES.size() and time >= float(LINES[_spoken][0]):
		_voice.speak("moon_surface/" + String(LINES[_spoken][1]))
		_voice.bus = &"Master" # It comes over the suit's radio.
		_spoken += 1
	if time >= LONG:
		_finish()


func _begin() -> void:
	if _back != null:
		_back.kill()
	time = 0.0
	_spoken = 0
	_play_radio(false)


func _finish() -> void:
	time = -1.0
	_waited = -INF # Once for each time somebody sits down.
	_set_sky(DAY)
	MoonBase.enter(self, "earthrise")
	var base := MoonBase.of(self)
	if base != null:
		base.tell(&"earthrise")
		base.memory["surface_earthrise"] = int(base.memory.get("surface_earthrise", 0)) + 1
	var trail := get_tree().get_first_node_in_group(MoonSurfaceTrail.GROUP) as MoonSurfaceTrail
	if trail != null:
		trail.show_going_home()
	ended.emit()


## Somebody stood up. Whatever the sky was doing, it goes back to what it was.
func stop() -> void:
	set_process(false)
	if time < 0.0:
		return
	time = -1.0
	_voice.quiet()
	create_tween().tween_property(_music, ^"volume_db", -60.0, BACK).finished.connect(_music.stop)
	var from := _now.duplicate()
	from.dusk = clampf(from.dusk, -7000.0, 7000.0)
	from.turn = from.turn - roundf(from.turn)
	var to := DAY.duplicate()
	to.dusk = -7000.0
	if _back != null:
		_back.kill()
	_back = create_tween()
	_back.tween_method(func(part: float) -> void:
		var mixed: Dictionary[String, float] = {}
		for key: String in DAY:
			mixed[key] = lerpf(from[key], to[key], part)
		_set_sky(mixed), 0.0, 1.0, BACK).set_trans(Tween.TRANS_SINE)
	_back.tween_callback(func() -> void: _set_sky(DAY))


## What the sky and land are at `t` seconds.
static func moment(t: float) -> Dictionary[String, float]:
	var dawn := smoothstep(80.0, LONG - 1.0, t)
	var night := smoothstep(7.5, 15.0, t) * (1.0 - smoothstep(81.0, 91.0, t))
	# The shadow of the hills comes over the land, slowest where the chairs are.
	var over := lerpf(-1.0, 1.0, smoothstep(0.0, 1.0, clampf(t / 19.0, 0.0, 1.0)) * (1.0 - dawn))
	var result: Dictionary[String, float] = {
		"dusk": signf(over) * pow(absf(over), 3.0) * 7000.0 if t > 0.01 else -100000.0,
		"sun": 1.0 - night,
		"low": smoothstep(0.0, 18.0, t) * (1.0 - dawn),
		"turn": t / LONG,
		"wheel": 0.85 * smoothstep(3.0, 76.0, t) * (1.0 - smoothstep(80.0, LONG, t)),
		"blue": smoothstep(41.0, 70.0, t) * (1.0 - smoothstep(80.0, 91.0, t)),
		"stars": night,
	}
	if t < 34.0: # She goes down as she is.
		result["high"] = lerpf(HEIGHT, -8.0, ease(clampf((t - 6.0) / 24.0, 0.0, 1.0), -1.7))
		result["size"] = USUAL
		result["full"] = 0.0
	else: # And comes up full, and larger than anybody remembers.
		var up := clampf((t - RISES) / 37.0, 0.0, 1.0)
		var high := lerpf(-10.5, 15.5, 1.0 - pow(1.0 - up, 1.45))
		result["high"] = lerpf(high, HEIGHT, dawn)
		result["size"] = lerpf(GRAND, USUAL, dawn)
		result["full"] = 1.0 - dawn
	return result


func _set_sky(to: Dictionary[String, float]) -> void:
	_now = to.duplicate()
	var base := MoonBase.of(self)
	if base == null or base.sky == null:
		return
	base.set_daylight(to.sun)
	var she := Basis(Vector3.UP, deg_to_rad(EAST)) * Vector3(0, sin(deg_to_rad(to.high)), cos(deg_to_rad(to.high)))
	if to.high == HEIGHT and to.size == USUAL:
		she = MoonBase.EARTH_AT
	base.set_earth(she, to.turn, to.wheel)
	var light := MoonBase.SUN_AT.lerp(Vector3(MoonBase.SUN_AT.x, -0.05, MoonBase.SUN_AT.z), to.low).normalized() if to.low > 0.0 else MoonBase.SUN_AT
	var sky := base.sky
	sky.set_shader_parameter(&"sun_at", light)
	sky.set_shader_parameter(&"earth_size", to.size)
	sky.set_shader_parameter(&"earth_sun", MoonBase.SUN_AT.slerp((-she + Vector3(-0.35, 0.2, 0)).normalized(), to.full))
	sky.set_shader_parameter(&"halo", to.blue)
	sky.set_shader_parameter(&"milky", to.stars * (1.0 - 0.8 * to.blue))
	# The light itself stays a little above level, or shadows would point up.
	var beam := Vector3(light.x, maxf(light.y, 0.05), light.z).normalized()
	base.sun.look_at_from_position(beam, Vector3.ZERO)
	_earthlight.visible = to.blue > 0.001
	_earthlight.light_energy = 0.62 * to.blue
	if _earthlight.visible:
		var above := Vector3(she.x, maxf(she.y, 0.0) + 0.42, she.z).normalized()
		_earthlight.look_at_from_position(above, Vector3.ZERO)
	var air := get_world_3d().environment
	if air != null:
		air.ambient_light_energy = lerpf(AMBIENT, lerpf(0.02, 0.07, to.blue), to.stars)
	if _lands.is_empty():
		_find_land()
	for land: ShaderMaterial in _lands:
		land.set_shader_parameter(&"dusk", to.dusk)
		land.set_shader_parameter(&"earthlit", to.blue)
		land.set_shader_parameter(&"glimmer", lerpf(1.0, 0.3, to.stars))
	MoonSurfaceKit.set_day(to.sun, to.blue)


func _find_land() -> void:
	var land := get_tree().get_first_node_in_group(MoonBase.GROUP).get_parent().find_child("Land", true, false)
	if land == null:
		return
	for node: Node in land.get_children():
		var look := (node as MeshInstance3D).material_override as ShaderMaterial if node is MeshInstance3D else null
		if look != null and look not in _lands:
			_lands.append(look)


## For pictures: the sky at a moment, from the seventh chair.
func show_moment(t: float) -> void:
	_set_sky(moment(t) if t >= 0.0 else DAY)
	card.view = Marker3D.new()
	add_child(card.view)
	card.view.global_position = seats[6].eye()
	card.view.global_rotation = Vector3(deg_to_rad(4), seats[6].facing(), 0)


func capture() -> Dictionary:
	return {"open": _is_open}


func restore(state: Dictionary) -> void:
	_is_open = bool(state.get("open", false))
	_lid.rotation.x = deg_to_rad(-104 if _is_open else 0)


func _exit_tree() -> void:
	MoonSurfaceKit.set_day(1.0)
