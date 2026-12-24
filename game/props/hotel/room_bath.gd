class_name HotelBath
extends Prop
## A bathtub that fills and drains, with a shower over it. The taps are at its
## -X end. A hot shower or bath fogs the mirrors nearby.
##
## Nothing here runs each frame unless water is moving.

const MIRRORS := &"hotel_mirror"
const LOW := 0.13
const DEEP := 0.31
const FILL := 0.035 # Of the whole tub each second.
const DRAIN := 0.07

## The big free-standing tub, which has a hand shower and no curtain.
@export var grand := false
@export var running := false
@export_range(0.0, 1.0) var level := 0.0

var plugged := true
var showering := false
var curtain_drawn := false

var _water: MeshInstance3D
var _stream: MeshInstance3D
var _rain: MeshInstance3D
var _steam: CPUParticles3D
var _curtain: Node3D
var _tap: Interactable
var _plug: Interactable
var _lever: Interactable
var _drape: Interactable
var _filling: AudioStreamPlayer3D
var _pouring: AudioStreamPlayer3D
var _end := -0.98 # Where the water comes in.

static var _puff: QuadMesh


func _ready() -> void:
	remember()
	var middle := 0.0 if grand else -0.27
	_end = -0.62 if grand else -0.95
	if grand:
		part(HotelParts.shared("bath_grand", _grand_tub), Vector3.ZERO)
		_water = part(HotelParts.shared("bath_water_grand", func() -> Array:
			return [HotelParts.lathe([Vector2(0.73, 0), Vector2(0, 0.001)], 0, 0, 0, "#a9cfcb r0.03 a0.5", Vector2(1, 0.46))]), Vector3.ZERO)
	else:
		_water = part(HotelParts.shared("bath_water", func() -> Array:
			return [HotelParts.box(1.5, 0.002, 0.58, middle, 0, 0, "#a9cfcb r0.03 a0.5")]), Vector3.ZERO)
	_stream = part(HotelParts.shared("bath_stream", func() -> Array:
		return [HotelParts.cylinder(0.022, 0.5, 0, -0.5, 0, "#d8ecf4 r0.05 a0.5")]), Vector3(_end + 0.07, 0.66, 0))
	_filling = loop("loop_hotel_bath", Vector3(_end, 0.4, 0), -9.0, 13.0)
	_tap = handle("", Vector3(0.26, 0.24, 0.36), Vector3(_end - 0.02, 0.74, 0), func(_player: Player) -> void:
		running = not running
		sound("hotel_tap_squeak", Vector3(_end, 0.7, 0), -14.0)
		_show())
	_plug = handle("", Vector3(0.12, 0.2, 0.16), Vector3(_end + 0.05, 0.5, 0.16 if not grand else 0.2), func(_player: Player) -> void:
		plugged = not plugged
		sound("click" if plugged else "hotel_drain", Vector3(_end, 0.2, 0), -9.0, 0.8 if plugged else 1.0)
		_show())
	if not grand:
		_add_shower()
	var seat := Seat.new()
	seat.name = "InTheTub"
	seat.prompt = "Get in the tub"
	seat.position = Vector3(middle + 0.42, 0.12, 0)
	seat.rotation.y = -PI / 2.0
	seat.size = Vector3(0.7, 0.66, 1.0)
	add_child(seat)
	seat.used.connect(func(_player: Player) -> void:
		if level > 0.3:
			sound("hotel_splash", Vector3(middle, 0.4, 0), -8.0)
			Captions.say(self, "Exactly warm enough."))
	_show()


func capture() -> Variant:
	return [running, level, plugged, showering, curtain_drawn]


func restore(saved: Variant) -> void:
	var state := saved as Array
	running = bool(state[0])
	level = float(state[1])
	plugged = bool(state[2])
	showering = bool(state[3])
	curtain_drawn = bool(state[4])
	_show()
	if _curtain != null:
		_curtain.scale.x = _gathered()


func is_steaming() -> bool:
	return showering or (running and level > 0.25)


func _process(delta: float) -> void:
	var change := (FILL if running else 0.0) + (FILL * 0.6 if showering else 0.0) - (0.0 if plugged else DRAIN)
	level = clampf(level + change * delta, 0.0, 1.0) # An overflow keeps it from spilling.
	_show_water()
	if _rain != null and showering:
		_rain.rotation.y = randf() * TAU
		_rain.position.y = 1.96 + randf() * 0.1
	if running and level > 0.25 and (_steam == null or not _steam.emitting):
		_show_steam()
	if not showering and ((change > 0.0 and level >= 1.0) or (change < 0.0 and level <= 0.0) or change == 0.0):
		set_process(false)


func _show() -> void:
	_tap.prompt = "Turn off the bath" if running else "Run a bath"
	_plug.prompt = "Pull the plug" if plugged else "Put in the plug"
	_stream.visible = running
	_play(_filling, running)
	if _rain != null:
		_rain.visible = showering
		_lever.prompt = "Turn off the shower" if showering else "Turn on the shower"
		_play(_pouring, showering)
		_drape.prompt = "Open the shower curtain" if curtain_drawn else "Draw the shower curtain"
		_drape.position.x = 0.5 if not curtain_drawn else 0.3
	_show_water()
	_show_steam()
	set_process(true) # It stops by itself.


func _play(speaker: AudioStreamPlayer3D, now: bool) -> void:
	if now and not speaker.playing:
		FloorManager.when_complete(speaker.play)
	elif not now:
		speaker.stop()


func _show_water() -> void:
	_water.visible = level > 0.01
	_water.position.y = LOW + DEEP * level
	if grand:
		_water.scale = Vector3.ONE * lerpf(0.86, 1.0, level)
		_water.scale.y = 1.0


func _show_steam() -> void:
	var now := is_steaming()
	if now and _steam == null:
		_add_steam()
	if _steam != null:
		_steam.emitting = now
	for mirror: Node in get_tree().get_nodes_in_group(MIRRORS):
		if (mirror as Node3D).global_position.distance_to(global_position) < 3.6:
			mirror.call(&"steam", now)


func _gathered() -> float:
	return 1.62 if curtain_drawn else 0.24


func _add_shower() -> void:
	_rain = part(HotelParts.shared("shower_rain", func() -> Array:
		var parts: Array = []
		for i: int in 22:
			var angle := i * 2.4
			var out := 0.02 + 0.05 * sqrt(i / 22.0) * 1.4
			parts.append(HotelParts.tube([Vector3(cos(angle) * out, -0.02 * (i % 4), sin(angle) * out), Vector3(cos(angle) * out * 2.6, -1.75, sin(angle) * out * 2.6)], 0.0022, "#e4f2f8 r0.1 a0.4"))
		return parts), Vector3(-0.72, 2.0, 0))
	_pouring = loop("loop_hotel_shower", Vector3(-0.72, 1.4, 0), -9.0, 13.0)
	_lever = handle("", Vector3(0.14, 0.26, 0.2), Vector3(-1.05, 1.16, 0), func(_player: Player) -> void:
		showering = not showering
		sound("hotel_tap_squeak", Vector3(-1, 1.2, 0), -14.0, 1.2)
		_show())
	_curtain = pivot(Vector3(0.62, 1.98, 0.42))
	_curtain.rotation.y = PI
	part(HotelParts.shared("shower_curtain", func() -> Array:
		return [HotelParts.cloth(1.0, 1.7, 8, 0.022, "hotel_china")]), Vector3.ZERO, _curtain)
	_curtain.scale.x = _gathered()
	_drape = handle("", Vector3(0.28, 1.2, 0.08), Vector3(0.5, 1.35, 0.42), func(_player: Player) -> void:
		curtain_drawn = not curtain_drawn
		sound("hotel_curtain", Vector3(0, 1.98, 0.4), -14.0, 1.35)
		create_tween().tween_property(_curtain, "scale:x", _gathered(), 0.7).set_trans(Tween.TRANS_SINE)
		_show())


func _add_steam() -> void:
	_steam = CPUParticles3D.new()
	_steam.amount = 12
	_steam.lifetime = 5.0
	_steam.position = Vector3(-0.4 if not grand else 0.0, 0.7, 0)
	_steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_steam.emission_box_extents = Vector3(0.6, 0.1, 0.25)
	_steam.direction = Vector3.UP
	_steam.spread = 25.0
	_steam.gravity = Vector3(0, 0.03, 0)
	_steam.initial_velocity_min = 0.08
	_steam.initial_velocity_max = 0.2
	_steam.scale_amount_min = 0.6
	_steam.scale_amount_max = 1.3
	var fade := Gradient.new()
	fade.colors = [Color(1, 1, 1, 0), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0)]
	fade.offsets = [0.0, 0.35, 1.0]
	_steam.color_ramp = fade
	if _puff == null:
		var soft := GradientTexture2D.new()
		soft.width = 64
		soft.height = 64
		soft.fill = GradientTexture2D.FILL_RADIAL
		soft.fill_from = Vector2(0.5, 0.5)
		soft.fill_to = Vector2(0.98, 0.5)
		var ramp := Gradient.new()
		ramp.colors = [Color(1, 1, 1, 1), Color(1, 1, 1, 0)]
		ramp.offsets = [0.0, 1.0]
		soft.gradient = ramp
		var material := StandardMaterial3D.new()
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.billboard_keep_scale = true # Or puffs not yet born show as dark spots.
		material.vertex_color_use_as_albedo = true
		material.albedo_texture = soft
		material.albedo_color = Color(0.8, 0.74, 0.66)
		_puff = QuadMesh.new()
		_puff.size = Vector2(0.7, 0.7)
		_puff.material = material
	_steam.mesh = _puff
	_steam.visibility_range_end = 9.0
	add_child(_steam)


## One long oval bowl on a stepped plinth, with taps standing beside its end.
static func _grand_tub() -> Array:
	var oval := Vector2(1, 0.48)
	return [
		HotelParts.lathe([Vector2(0.68, 0.09), Vector2(0.7, 0.1), Vector2(0.8, 0.32), Vector2(0.85, 0.55), Vector2(0.88, 0.6), Vector2(0.87, 0.615),
				Vector2(0.84, 0.6), Vector2(0.78, 0.5), Vector2(0.72, 0.18), Vector2(0.62, 0.1), Vector2(0.0, 0.1)], 0, 0, 0, "hotel_china", oval),
		HotelParts.lathe([Vector2(0.74, 0.0), Vector2(0.74, 0.05), Vector2(0.7, 0.05), Vector2(0.7, 0.1), Vector2(0.0, 0.1)], 0, 0, 0, "hotel_gold", oval),
		HotelParts.lathe([Vector2(0.872, 0.585), Vector2(0.888, 0.6), Vector2(0.872, 0.612)], 0, 0, 0, "hotel_gold", oval),
		HotelParts.tube([Vector3(-0.96, 0, -0.07), Vector3(-0.96, 0.74, -0.07), Vector3(-0.9, 0.8, -0.03), Vector3(-0.62, 0.8, 0), Vector3(-0.55, 0.77, 0), Vector3(-0.55, 0.7, 0)], 0.018, "hotel_gold"),
		HotelParts.tube([Vector3(-0.96, 0, 0.07), Vector3(-0.96, 0.74, 0.07), Vector3(-0.9, 0.8, 0.03)], 0.018, "hotel_gold"),
		HotelParts.box(0.02, 0.02, 0.12, -0.96, 0.62, -0.07, "hotel_gold", 0.008), HotelParts.box(0.02, 0.02, 0.12, -0.96, 0.62, 0.07, "hotel_gold", 0.008),
		HotelParts.tube([Vector3(-0.62, 0.6, 0.2), Vector3(-0.6, 0.45, 0.2), Vector3(-0.55, 0.14, 0.1)], 0.004, "hotel_gold"),
	]
