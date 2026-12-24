extends Prop
## The lighting desk, 1962. Pick a tank, then set its light with a key or with
## the dial. The drawing on the back shows every tank as it is now.
##
## Everything on the panels is a "control": a place, a size and what it does.

const LAMP := preload("res://game/props/aquarium/keepers_lamp.gdshader")
const SCREEN := preload("res://game/props/aquarium/keepers_screen.gdshader")
const ALL := "all"
## On the drawing, but on no plan of the building.
const TEN := "ten"

## The sloping panel and the upright one, in meters.
const SLOPE := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0.3404, -0.9403), Vector3(0, 0.9403, 0.3404)), Vector3(0, 0.8895, 0.2164))
const SLOPE_SIZE := Vector2(1.84, 0.478)
const BACK := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0.9944, -0.1061), Vector3(0, 0.1061, 0.9944)), Vector3(0, 1.345, -0.0585))
const DRAWING_SIZE := Vector2(1.2, 0.66)
const DRAWING_AT := Vector2(-0.31, 0.01)
const MONITOR_AT := Vector2(0.615, 0.095)
const MONITOR_SIZE := Vector2(0.46, 0.345)
const DIAL_AT := Vector2(-0.7, -0.008)
const DIAL_REACH := 0.13

const TINTS: Dictionary[StringName, Color] = {
	&"day": Color("ffe9b0"), &"dusk": Color("ff8a3c"), &"moon": Color("5a8cff"), &"black": Color("a040ff"), &"off": Color("4a6460"),
}
const MODE_NAMES: Dictionary[StringName, String] = {
	&"day": "DAY", &"dusk": "DUSK", &"moon": "MOON", &"black": "BLACK LIGHT", &"off": "OFF",
}
const MODE_HOURS: Dictionary[StringName, float] = {&"day": 12.0, &"dusk": 18.5, &"moon": 23.0, &"off": 3.5}
## Every tank's light, then the tanks that differ.
const SCENES: Dictionary[String, Dictionary] = {
	"opening": {"rest": &"day"},
	"closing": {"rest": &"dusk"},
	"night": {"rest": &"moon", "jellies": &"black", "reef": &"black", "anglerfish": &"off", "gulper_eel": &"off", "vampire_squid": &"off", "hatchetfish": &"off"},
	"deep": {"rest": &"black"},
	"storm": {"rest": &"moon"},
}
const SCENE_NAMES: Dictionary[String, String] = {
	"opening": "OPENING", "closing": "CLOSING", "night": "NIGHT WALK", "deep": "BLACK TIDE", "storm": "STORM",
}
const SHORT_NAMES: Dictionary[String, String] = {
	"harbor": "HARBOR", "ocean": "OCEAN", "reef": "REEF", "kelp": "KELP", "nine": "EXHIBIT 9", "den": "THE DEN", "well": "THE WELL",
	"anglerfish": "PORTHOLE 1", "gulper_eel": "PORTHOLE 2", "vampire_squid": "PORTHOLE 3", "hatchetfish": "PORTHOLE 4",
	"jellies": "JELLIES", ALL: "ALL TANKS", TEN: "10",
}


## A key, lamp or dial that the pointer can find.
class Control3 extends RefCounted:
	var id := ""
	var kind := "" # tank, lamp, mode or scene
	var on_slope := true
	var at := Vector2.ZERO
	var size := Vector2.ZERO
	var index := 0
	var many: MultiMesh
	var pressed := 0.0
	var lit := 0.0


var selected := ALL
var hour := 12.0
var storm := false
## The light last asked for, for tanks that are not on this floor.
var wishes: Dictionary = {}

var _station: PropStation
var _controls: Array[Control3] = []
var _hover: Control3
var _knob: Node3D
var _readout: Label3D
var _tanks: Dictionary[String, Tank] = {}
var _dragging := false
var _ten_out := 0.0
var _strike := 4.0
var _look_again := 0.0
var _screen: ShaderMaterial
var _eye: Camera3D
var _view: SubViewport
var _dial_beat := 0


func _ready() -> void:
	remember()
	_make_panels()
	_make_dial()
	_make_monitor()
	_station = station("Set the lights", "", Vector3(1.9, 0.9, 0.5), Vector3(0, 1.2, 0.24), Vector3(0, 1.52, 0.98), Vector3(0, 1.08, -0.02))
	_station.name = "Desk"
	_station.wants_mouse = true
	_station.field_of_view = 62.0
	_station.hint = "Click a tank, then its light      Scroll or drag the dial"
	_station.pressed.connect(_on_input)
	_station.began.connect(_switch_on.bind(true))
	_station.finished.connect(_switch_on.bind(false))
	_show(1.0)


# --- What the desk does ---

static func tank_ids() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(SeaLife.tanks().keys())
	return ids


static func short_name(id: String) -> String:
	return SHORT_NAMES.get(id, KeepersKit.tank_name(id).to_upper())


func light_of(id: String) -> StringName:
	if _tanks.has(id) and is_instance_valid(_tanks[id]):
		return _tanks[id].lights
	return StringName(String(wishes.get(id, "day")))


func select(id: String) -> void:
	selected = id
	if id != ALL and id != TEN and MODE_HOURS.has(light_of(id)) and mode_at(hour) != light_of(id):
		hour = MODE_HOURS[light_of(id)]
	_aim_monitor()
	_write()


## Sets the light of whatever is selected.
func set_mode(mode: StringName, move_dial := true) -> void:
	storm = false
	if move_dial and MODE_HOURS.has(mode):
		hour = MODE_HOURS[mode]
	if selected == TEN:
		if mode == &"off":
			_ten_out = 1.7
			sound("breaker", Vector3(0, 0.9, 0.2), -14.0, 0.7)
			await get_tree().create_timer(1.8, false).timeout
			Captions.say(self, "It came back on.")
		_write()
		return
	for id: String in (tank_ids() if selected == ALL else [selected] as Array[String]):
		_set_tank(id, mode)
	fact("aquarium_lights_set")
	_write()


func set_scene(id: String) -> void:
	var plan := SCENES[id]
	storm = id == "storm"
	_strike = 2.5
	selected = ALL
	for tank: String in tank_ids():
		_set_tank(tank, plan.get(tank, plan.rest))
	hour = MODE_HOURS.get(plan.rest, hour)
	if storm:
		sound("aquarium_thunder", Vector3(0, 2.0, 0), -10.0)
	fact("aquarium_scene_" + id)
	_write()


func _set_tank(id: String, mode: StringName) -> void:
	wishes[id] = String(mode)
	if _tanks.is_empty():
		_find_tanks()
	if _tanks.has(id):
		_tanks[id].set_lights(mode)


## What the sky is doing at an hour. The small hours have no light at all.
static func mode_at(time: float) -> StringName:
	time = fposmod(time, 24.0)
	if time >= 7.0 and time < 17.0:
		return &"day"
	if (time >= 5.0 and time < 7.0) or (time >= 17.0 and time < 20.0):
		return &"dusk"
	return &"off" if time >= 2.0 and time < 5.0 else &"moon"


func turn_dial(hours: float) -> void:
	var before := mode_at(hour)
	hour = fposmod(hour + hours, 24.0)
	if floori(hour) != _dial_beat:
		_dial_beat = floori(hour)
		sound("click", Vector3(DIAL_AT.x, 0.95, 0.2), -16.0, 1.3)
	if mode_at(hour) != before:
		set_mode(mode_at(hour), false)
	_write()


func _find_tanks() -> void:
	_tanks.clear()
	for tank: Tank in Tank.all(self):
		_tanks[tank.tank_id] = tank


func capture() -> Variant:
	return {"selected": selected, "hour": hour, "storm": storm, "wishes": wishes}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	selected = String(saved.get("selected", ALL))
	hour = float(saved.get("hour", 12.0))
	storm = bool(saved.get("storm", false))
	wishes = (saved.get("wishes", {}) as Dictionary).duplicate()
	_find_tanks()
	_write()


# --- Every frame ---

func _process(delta: float) -> void:
	if storm:
		_blow(delta)
	if not KeepersKit.near(self, 9.0):
		return
	_look_again -= delta
	if _look_again <= 0.0:
		_look_again = 2.0
		_find_tanks()
	_show(delta)


## Lightning, slowly: a tank swells toward day and sinks back.
func _blow(delta: float) -> void:
	_strike -= delta
	if _strike > 0.0:
		return
	_strike = randf_range(2.5, 7.0)
	var seen: Array[Tank] = []
	for tank: Tank in Tank.all(self):
		if tank.awake and tank.is_inside_tree():
			seen.append(tank)
	if seen.is_empty():
		return
	var tank := seen.pick_random() as Tank
	tank.set_lights(&"day")
	await get_tree().create_timer(randf_range(0.3, 0.6), false).timeout
	if storm and is_instance_valid(tank):
		tank.set_lights(&"moon")
		if randf() < 0.6:
			await get_tree().create_timer(randf_range(0.8, 2.0), false).timeout
			if is_instance_valid(tank):
				Sounds.play(tank, "aquarium_thunder", tank.water.get_center(), -12.0, randf_range(0.8, 1.05))


func _show(delta: float) -> void:
	_ten_out = maxf(_ten_out - delta, 0.0)
	var time := Time.get_ticks_msec() / 1000.0
	var ease_in := 1.0 - exp(-12.0 * delta)
	var current: StringName = light_of(tank_ids()[0]) if selected == ALL else light_of(selected)
	for control: Control3 in _controls:
		var tint := Color("f2e6c4")
		var wanted := 0.32
		match control.kind:
			"tank", "lamp":
				if control.id == TEN:
					tint = Color("bfffd8")
					wanted = 0.0 if _ten_out > 0.6 else (1.1 if fmod(time * 9.0, 1.0) > 0.4 or _ten_out <= 0.0 else 0.1)
				elif control.id != ALL:
					var mode := light_of(control.id)
					tint = TINTS[mode]
					wanted = 0.12 if mode == &"off" else 0.75
				if control.id == selected:
					wanted += 0.45 + 0.25 * sin(time * 4.0)
			"mode":
				tint = TINTS[StringName(control.id)]
				wanted = 1.25 if StringName(control.id) == current and selected != TEN else 0.3
			"scene":
				tint = Color("ff9a5a") if control.id == "storm" else Color("a9e0cf")
				wanted = 1.2 if storm and control.id == "storm" else 0.35
		if control.kind == "lamp":
			wanted *= 2.4
		if control == _hover:
			wanted += 0.35
		control.lit = lerpf(control.lit, wanted, ease_in)
		control.pressed = maxf(control.pressed - delta * 5.0, 0.0)
		control.many.set_instance_color(control.index, tint)
		control.many.set_instance_transform(control.index, Transform3D(Basis.IDENTITY,
				Vector3(control.at.x, control.at.y, 0.012 - 0.007 * control.pressed if control.kind != "lamp" else 0.003)))
		var middle := Vector2(control.at.x / SLOPE_SIZE.x + 0.5, 0.5 - control.at.y / SLOPE_SIZE.y)
		control.many.set_instance_custom_data(control.index, Color(middle.x, middle.y, control.lit, 0))
	_knob.rotation.z = lerp_angle(_knob.rotation.z, -(hour - 12.0) / 24.0 * TAU, ease_in)


# --- The pointer and the keys ---

func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var at := (event as InputEventMouseMotion).position
		if _dragging:
			var here := _point(at, SLOPE) - DIAL_AT
			var wanted := 12.0 + atan2(here.x, here.y) / TAU * 24.0
			turn_dial(fposmod(wanted - hour + 12.0, 24.0) - 12.0)
		else:
			_hover = _control_at(at)
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.pressed and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			turn_dial(0.5 if button.button_index == MOUSE_BUTTON_WHEEL_UP else -0.5)
		elif button.button_index == MOUSE_BUTTON_LEFT:
			_dragging = button.pressed and _point(button.position, SLOPE).distance_to(DIAL_AT) < DIAL_REACH + 0.06
			if button.pressed and not _dragging:
				var under := _control_at(button.position)
				if under != null:
					push(under)
				elif Rect2(MONITOR_AT - MONITOR_SIZE / 2.0, MONITOR_SIZE).has_point(_point(button.position, BACK)):
					_step(1)
	elif event.is_action_pressed(&"right") or event.is_action_pressed(&"left"):
		_step(1 if event.is_action_pressed(&"right") else -1)
	elif event.is_action_pressed(&"forward", true) or event.is_action_pressed(&"back", true):
		turn_dial(0.5 if event.is_action_pressed(&"forward", true) else -0.5)
	else:
		var number := Captions.picked(event)
		if number >= 0 and number < Tank.MODES.size():
			set_mode(Tank.MODES[number])


func push(control: Control3) -> void:
	control.pressed = 1.0
	sound("aquarium_shutter", Vector3(control.at.x, 0.95, 0.2), -10.0, 1.25 if control.kind == "tank" else 0.95)
	match control.kind:
		"tank", "lamp":
			select(control.id)
		"mode":
			set_mode(StringName(control.id))
		"scene":
			set_scene(control.id)


func _step(by: int) -> void:
	var order: Array[String] = [ALL]
	order.append_array(tank_ids())
	order.append(TEN)
	sound("aquarium_shutter", Vector3(0, 0.95, 0.2), -12.0, 1.25)
	select(order[posmod(order.find(selected) + by, order.size())])


func find_control(kind: String, id: String) -> Control3:
	for control: Control3 in _controls:
		if control.kind == kind and control.id == id:
			return control
	return null


func _control_at(at: Vector2) -> Control3:
	var low := _point(at, SLOPE)
	var high := _point(at, BACK)
	for control: Control3 in _controls:
		var here := low if control.on_slope else high
		if Rect2(control.at - control.size / 2.0, control.size).has_point(here):
			return control
	return null


## Where a point on the screen falls on one of the panels.
func _point(at: Vector2, panel: Transform3D) -> Vector2:
	var camera := get_viewport().get_camera_3d()
	var place := global_transform * panel
	var hit: Variant = Plane(place.basis.z.normalized(), place.origin).intersects_ray(camera.project_ray_origin(at), camera.project_ray_normal(at))
	if hit == null:
		return Vector2(99, 99)
	var here := place.affine_inverse() * (hit as Vector3)
	return Vector2(here.x, here.y)


func _write() -> void:
	if selected == TEN:
		_readout.text = "10   LEAVE ON"
	elif storm:
		_readout.text = "ALL TANKS   STORM"
	else:
		var mode := mode_at(hour) if selected == ALL else light_of(selected)
		_readout.text = "%s   %s" % [short_name(selected), "" if selected == ALL else MODE_NAMES[mode]]


# --- Building it ---

func _make_panels() -> void:
	var slope := pivot(Vector3.ZERO)
	slope.transform = SLOPE
	var back := pivot(Vector3.ZERO)
	back.transform = BACK
	var keys: Array[Control3] = []
	var i := 0
	for mode: StringName in Tank.MODES:
		keys.append(_control("mode", mode, Vector2(-0.36 + i * 0.118, 0.115), Vector2(0.108, 0.075)))
		i += 1
	i = 0
	var scenes: Array[Control3] = []
	for id: String in SCENES:
		scenes.append(_control("scene", id, Vector2(-0.36 + i * 0.118, -0.085), Vector2(0.108, 0.052)))
		i += 1
	var order: Array[String] = [ALL]
	order.append_array(tank_ids())
	var picks: Array[Control3] = []
	for place: int in mini(order.size(), 14):
		picks.append(_control("tank", order[place], Vector2(0.38 + (place % 3) * 0.182, 0.158 - (place / 3) * 0.082), Vector2(0.17, 0.056)))
	picks.append(_control("tank", TEN, Vector2(0.38 + 2 * 0.182, 0.158 - 4 * 0.082), Vector2(0.17, 0.056)))
	var sky: Array[Color] = []
	for quarter: int in 96:
		var mode := mode_at(quarter / 4.0 + 0.125)
		sky.append(TINTS[mode].lerp(ENAMEL, 0.6 if mode == &"off" else 0.15))
	var sheet := _sheet(SLOPE_SIZE, 1100.0, SlopeArt.new(keys + scenes + picks, sky))
	_face(slope, SLOPE_SIZE, Vector2.ZERO, sheet)
	for group: Array in [[keys, 0.011], [scenes, 0.009], [picks, 0.009]]:
		var some: Array[Control3] = []
		some.assign(group[0])
		_lamps(slope, some, Blocks.rounded_mesh(Vector3(some[0].size.x, some[0].size.y, 0.024), group[1], "white_gloss"), sheet)

	var jewels: Array[Control3] = []
	for id: String in tank_ids() + ([TEN] as Array[String]):
		var jewel := _control("lamp", id, DRAWING_AT + DrawingArt.lamp_place(id), Vector2(0.03, 0.03))
		jewel.on_slope = false
		jewels.append(jewel)
	_face(back, DRAWING_SIZE, DRAWING_AT, _sheet(DRAWING_SIZE, 1400.0, DrawingArt.new()))
	_lamps(back, jewels, KeepersKit.lathe([Vector2(0, 0.0065), Vector2(0.0035, 0.006), Vector2(0.0065, 0.004), Vector2(0.008, 0.0)], "white_gloss", 16), null)
	var rims: Array[Array] = []
	for jewel: Control3 in jewels:
		rims.append([KeepersKit.lathe([Vector2(0.008, 0), Vector2(0.008, 0.004), Vector2(0.0105, 0.003), Vector2(0.0115, 0)], "aq_brass", 16), KeepersKit.turned(Vector3(90, 0, 0), Vector3(jewel.at.x, jewel.at.y, 0.002))])
	for edge: Array in [[Vector2(0, 0.5), Vector2(1, 0)], [Vector2(0, -0.5), Vector2(1, 0)], [Vector2(-0.5, 0), Vector2(0, 1)], [Vector2(0.5, 0), Vector2(0, 1)]]:
		var along: Vector2 = edge[1] * DRAWING_SIZE
		rims.append([Blocks.rounded_mesh(Vector3(maxf(along.x, 0.014) + 0.007, maxf(along.y, 0.014), 0.016), 0.005, "aq_brass"),
				Vector3(DRAWING_AT.x + edge[0].x * DRAWING_SIZE.x, DRAWING_AT.y + edge[0].y * DRAWING_SIZE.y, 0.004)])
	# The monitor's hood and the strip the readout sits in.
	var bezel := PackedVector2Array()
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		bezel.append(corner * MONITOR_SIZE / 2.0 + corner * 0.02)
	rims.append([Blocks.rounded_mesh(Vector3(MONITOR_SIZE.x + 0.075, MONITOR_SIZE.y + 0.075, 0.05), 0.022, "#17191a r0.35"), Vector3(MONITOR_AT.x, MONITOR_AT.y, 0.0)])
	rims.append([Blocks.rounded_mesh(Vector3(0.46, 0.066, 0.02), 0.008, "aq_brass"), Vector3(MONITOR_AT.x, -0.18, 0.002)])
	rims.append([Blocks.rounded_mesh(Vector3(0.435, 0.046, 0.02), 0.006, "#120c06 r0.2"), Vector3(MONITOR_AT.x, -0.18, 0.004)])
	for i2: int in 3:
		rims.append([KeepersKit.lathe([Vector2(0, 0.018), Vector2(0.011, 0.016), Vector2(0.014, 0)], "aq_brass", 16), KeepersKit.turned(Vector3(90, 0, 0), Vector3(MONITOR_AT.x - 0.08 + i2 * 0.08, -0.268, 0.002))])
	part(KeepersKit.join(rims), Vector3.ZERO, back)
	_readout = words("", 0.034, Vector3(MONITOR_AT.x, -0.18, 0.0155), Color("ffb347"), "terminal", back)
	_write()


func _control(kind: String, id: String, at: Vector2, size: Vector2) -> Control3:
	var made := Control3.new()
	made.kind = kind
	made.id = id
	made.at = at
	made.size = size
	_controls.append(made)
	return made


func _lamps(panel: Node3D, group: Array[Control3], mesh: ArrayMesh, sheet: Texture2D) -> void:
	var glow := ShaderMaterial.new()
	glow.shader = LAMP
	if sheet != null:
		glow.set_shader_parameter(&"sheet", sheet)
		glow.set_shader_parameter(&"has_sheet", 1.0)
	else:
		glow.set_shader_parameter(&"dome", 1.0)
	glow.set_shader_parameter(&"panel", SLOPE_SIZE)
	if sheet == null: # Jewels are turned; lay them on the panel.
		mesh = KeepersKit.join([[mesh, KeepersKit.turned(Vector3(90, 0, 0))]])
	mesh.surface_set_material(0, glow)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = group.size()
	for i: int in group.size():
		group[i].index = i
		group[i].many = many
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	panel.add_child(node)


func _sheet(size: Vector2, dots: float, art: Control) -> Texture2D:
	var paper := SubViewport.new()
	paper.size = Vector2i(size * dots)
	paper.disable_3d = true
	paper.render_target_update_mode = SubViewport.UPDATE_ONCE
	art.size = size * dots
	art.set(&"dots", dots)
	add_child(paper)
	paper.add_child(art)
	return paper.get_texture()


func _face(panel: Node3D, size: Vector2, at: Vector2, picture: Texture2D) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	var enamel := StandardMaterial3D.new()
	enamel.albedo_texture = picture
	enamel.roughness = 0.3
	enamel.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	enamel.emission_enabled = true # Lit from under the hood, enough to read.
	enamel.emission_texture = picture
	enamel.emission_energy_multiplier = 0.16
	quad.material = enamel
	part(quad, Vector3(at.x, at.y, 0.003), panel)


func _make_dial() -> void:
	var slope := pivot(Vector3.ZERO)
	slope.transform = SLOPE
	_knob = pivot(Vector3(DIAL_AT.x, DIAL_AT.y, 0.004), slope)
	var parts: Array[Array] = [
		[KeepersKit.lathe([Vector2(0, 0.034), Vector2(0.03, 0.036), Vector2(0.036, 0.044), Vector2(0.068, 0.044), Vector2(0.076, 0.036), Vector2(0.079, 0.012), Vector2(0.096, 0.008), Vector2(0.1, 0.0)], "aq_brass", 48), KeepersKit.turned(Vector3(90, 0, 0))],
		[Blocks.rounded_mesh(Vector3(0.007, 0.06, 0.004), 0.0015, "#8a2f22 r0.3"), Vector3(0, 0.058, 0.044)],
		[Shapes.prism(PackedVector2Array([Vector2(-0.008, 0), Vector2(0.008, 0), Vector2(0, 0.026)]), 0.004, Blocks.material("#8a2f22 r0.3")), Vector3(0, 0.098, 0.006)],
	]
	for i: int in 30:
		var angle := TAU * i / 30.0
		parts.append([Blocks.box_mesh(Vector3(0.006, 0.006, 0.024), "aq_brass"), Transform3D(Basis(Vector3.BACK, angle), Vector3(cos(angle), sin(angle), 0) * 0.0785 + Vector3(0, 0, 0.024))])
	part(KeepersKit.join(parts), Vector3.ZERO, _knob)


func _make_monitor() -> void:
	var back := pivot(Vector3.ZERO)
	back.transform = BACK
	var quad := QuadMesh.new()
	quad.size = MONITOR_SIZE
	_screen = ShaderMaterial.new()
	_screen.shader = SCREEN
	quad.material = _screen
	part(quad, Vector3(MONITOR_AT.x, MONITOR_AT.y, 0.0265), back)


# --- The monitor ---

## The picture is only drawn while somebody sits here.
func _switch_on(on: bool) -> void:
	_hover = null
	_dragging = false
	if on and _view == null:
		_view = SubViewport.new()
		_view.size = Vector2i(400, 300)
		_view.positional_shadow_atlas_size = 0
		add_child(_view)
		_eye = Camera3D.new()
		_eye.fov = 78.0
		_eye.near = 0.02
		_eye.far = 24.0
		_eye.cull_mask = 1 # Not the city.
		var plain := Environment.new()
		plain.background_mode = Environment.BG_COLOR
		plain.background_color = Color("02070a")
		plain.tonemap_mode = Environment.TONE_MAPPER_ACES
		_eye.environment = plain
		_view.add_child(_eye)
		_screen.set_shader_parameter(&"picture", _view.get_texture())
	if on:
		_find_tanks()
		_aim_monitor()
		_write()
	if _view != null:
		_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if is_inside_tree():
		create_tween().tween_method(func(amount: float) -> void:
			_screen.set_shader_parameter(&"power", amount), 0.0 if on else 1.0, 1.0 if on else 0.0, 0.5)


func _aim_monitor() -> void:
	if _eye == null:
		return
	var id := selected
	if id == ALL:
		id = "ocean" if _tanks.has("ocean") else (String(_tanks.keys()[0]) if not _tanks.is_empty() else "")
	_screen.set_shader_parameter(&"wet", 1.0 if id == TEN else 0.0)
	if _tanks.has(id):
		var place := view_into(_tanks[id].water)
		_eye.global_transform = Transform3D(Basis.IDENTITY, _tanks[id].global_position) * place
	elif id == TEN: # Whatever is in there is looking at this desk.
		_eye.global_position = to_global(Vector3(1.0, 2.35, 2.5))
		_eye.look_at(to_global(Vector3(-0.1, 1.0, 0.2)))


## From one end of the water toward the other, a little above the middle.
static func view_into(water: AABB) -> Transform3D:
	var middle := water.get_center()
	var way := Vector3(1, 0, 0) if water.size.x >= water.size.z else Vector3(0, 0, 1)
	var reach := maxf(water.size.x, water.size.z) / 2.0 - 0.12
	var from := middle - way * reach + Vector3.UP * water.size.y * 0.2
	var to := middle + way * reach * 0.4 - Vector3.UP * water.size.y * 0.12
	if water.size.y > 12.0: # A shaft: look down it.
		from = Vector3(middle.x, water.end.y - 0.5, middle.z) - way * reach * 0.7
		to = middle
	return Transform3D(Basis.looking_at(to - from), from)


# --- The printed panels ---

const ENAMEL := Color("1e4a42")
const CREAM := Color("efe6cc")
const GOLD := Color("d8b468")


class SlopeArt extends Control:
	var dots := 1000.0
	var keys: Array[Control3] = []
	## The color of each quarter of an hour.
	var sky: Array[Color] = []

	func _init(all_keys: Array[Control3], all_sky: Array[Color]) -> void:
		keys = all_keys
		sky = all_sky

	func _at(place: Vector2) -> Vector2:
		return size / 2.0 + Vector2(place.x, -place.y) * dots

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), ENAMEL)
		draw_rect(Rect2(Vector2.ONE * 9, size - Vector2.ONE * 18), GOLD, false, 2.0)
		var title := Lettering.font("sign")
		var deco := Lettering.font("deco")
		for line: Array in [["LIGHT", Vector2(-0.124, 0.176)], ["SCENE", Vector2(-0.124, -0.032)], ["TANK", Vector2(0.562, 0.202)]]:
			var at := _at(line[1])
			var wide := 0.29 if line[0] != "TANK" else 0.27
			draw_line(at - Vector2(wide * dots, 9), at - Vector2(52, 9), GOLD, 2.0)
			draw_line(at + Vector2(52, -9), at + Vector2(wide * dots, -9), GOLD, 2.0)
			KeepersKit.ink(self, title, at - Vector2(60, 0), line[0], HORIZONTAL_ALIGNMENT_CENTER, 120, 26, CREAM)
		KeepersKit.ink(self, deco, _at(Vector2(-0.36, -0.185)), "FULL FATHOM", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, GOLD)
		KeepersKit.ink(self, title, _at(Vector2(-0.36, -0.212)), "LIGHTING CONTROL   1962", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, CREAM)
		_draw_hours(title)
		for key: Control3 in keys:
			var box := Rect2(_at(key.at) - key.size * dots / 2.0, key.size * dots)
			draw_rect(box.grow(6), Color("0a1715"))
			draw_rect(box, Color.WHITE)
			var text := key.id
			match key.kind:
				"mode":
					text = "BLACK" if key.id == "black" else String(MODE_NAMES[StringName(key.id)])
				"scene":
					text = SCENE_NAMES[key.id]
				"tank":
					text = SHORT_NAMES.get(key.id, KeepersKit.tank_name(key.id).to_upper())
			var points := 27 if key.kind == "mode" else 21
			while title.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > box.size.x - 14:
				points -= 1
			KeepersKit.ink(self, title, Vector2(box.position.x, box.get_center().y + points * 0.36), text, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, points, Color("0c1412"))
		KeepersKit.dry(self)

	## The ring round the dial: what the sky does at each hour.
	func _draw_hours(font: Font) -> void:
		var middle := _at(DIAL_AT)
		var out := 0.155 * dots
		for step: int in 96:
			var from := (step / 4.0 - 12.0) / 24.0 * TAU - PI / 2.0
			draw_arc(middle, out - 8, from, from + TAU / 96.0 + 0.004, 4, sky[step], 20.0)
		draw_arc(middle, out - 21, 0, TAU, 96, GOLD, 2.0, true)
		draw_arc(middle, out + 4, 0, TAU, 96, GOLD, 2.0, true)
		for each: int in 24:
			var way := Vector2.from_angle((each - 12.0) / 24.0 * TAU - PI / 2.0)
			draw_line(middle + way * (out - 40), middle + way * (out - 22), CREAM, 4.0 if each % 6 == 0 else 2.0, true)
			if each % 3 == 0:
				var text: String = {0: "12", 12: "12"}.get(each, str(each % 12))
				KeepersKit.ink(self, font, middle + way * (out + 25) + Vector2(-20, 9), text, HORIZONTAL_ALIGNMENT_CENTER, 40, 25 if each % 6 == 0 else 20, CREAM)


## Both storeys, drawn from the tanks' own numbers.
class DrawingArt extends Control:
	const SCALE := 0.0133
	## Where plan [0, 0] falls on the panel for each storey, in meters.
	const CENTERS: Array[Vector2] = [Vector2(0.295, 0.03), Vector2(-0.295, 0.03)]
	const TEN_BOX := Rect2(2.0, 17.0, 7.0, 3.4)
	const ROOMS: Array[Array] = [
		[1, -8.0, 1.3, 8.0, 6.8, "SURFACE"], [1, -20.0, 1.6, -8.0, 15.0, "HARBOR"], [1, -20.0, -5.0, -8.0, 1.6, "REEF"], [1, -20.0, -15.0, -8.0, -5.0, "SHALLOWS"],
		[1, -8.0, -15.0, 8.0, -5.0, "BONE ROOM"], [1, 8.0, -15.0, 20.0, -5.0, "THE WELL"], [1, 8.0, -5.0, 20.0, 1.6, "KEEPERS"], [1, 8.0, 1.6, 20.0, 15.0, "SHOP"],
		[0, -8.0, 1.3, 8.0, 6.8, "BLUE HOUR"], [0, -20.0, -5.0, -8.0, 1.6, "HOLDFAST"], [0, -20.0, 1.6, -8.0, 15.0, "TWILIGHT"], [0, -8.0, -15.0, 8.0, -5.0, "MIDNIGHT"],
		[0, 8.0, -15.0, 20.0, -5.0, "UNDERTOW"], [0, 8.0, -5.0, 20.0, 1.6, "LISTENING"], [0, 8.0, 1.6, 20.0, 15.0, "TIDE ROOM"], [0, -20.0, -15.0, -8.0, -5.0, "PUMPS"],
	]

	var dots := 1000.0

	## The lamp's place from the middle of the drawing.
	static func lamp_place(id: String) -> Vector2:
		if id == TEN:
			var middle := TEN_BOX.get_center()
			return _place(0, middle.x, middle.y)
		var water := SeaLife.box(SeaLife.tanks()[id])
		var at := water.get_center()
		return _place(1 if water.end.y > 4.2 else 0, at.x, at.z)

	static func _place(storey: int, x: float, z: float) -> Vector2:
		return CENTERS[storey] + Vector2(x, -z) * SCALE

	func _at(storey: int, x: float, z: float) -> Vector2:
		var place := _place(storey, x, z)
		return size / 2.0 + Vector2(place.x, -place.y) * dots

	func _box(storey: int, x1: float, z1: float, x2: float, z2: float) -> Rect2:
		var from := _at(storey, x1, z1)
		return Rect2(from, _at(storey, x2, z2) - from)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("123430"))
		for i: int in 60: # Drafting paper, faintly.
			draw_line(Vector2(i * 28.0, 0), Vector2(i * 28.0, size.y), Color(1, 1, 1, 0.022))
			draw_line(Vector2(0, i * 28.0), Vector2(size.x, i * 28.0), Color(1, 1, 1, 0.022))
		var font := Lettering.font("sign")
		var light := Lettering.font("sign_light")
		for id: String in SeaLife.tanks():
			var water := SeaLife.box(SeaLife.tanks()[id])
			for storey: int in 2:
				var base := storey * 4.0
				if water.position.y < base + 3.0 and water.end.y > base + 1.0:
					var box := _box(storey, water.position.x, water.position.z, water.end.x, water.end.z)
					draw_rect(box, Color("2f8f94"))
					draw_rect(box.grow(-3), Color("1f6a72"))
		for room: Array in ROOMS:
			var box := _box(room[0], room[1], room[2], room[3], room[4])
			draw_rect(box, CREAM, false, 2.5)
			var middle := box.get_center()
			if room[5] in ["SURFACE", "BLUE HOUR"]:
				middle.y = box.position.y + box.size.y * 0.5
			elif room[5] in ["HARBOR", "REEF"]:
				middle.x += 26
			elif room[5] in ["THE WELL", "UNDERTOW"]:
				middle.y = box.end.y - 14
			KeepersKit.ink(self, light, middle + Vector2(-110, 8), room[5], HORIZONTAL_ALIGNMENT_CENTER, 220, 23, Color(CREAM, 0.85))
		for storey: int in 2:
			var lift := _box(storey, -1.3, -1.3, 1.3, 1.3)
			draw_rect(lift, CREAM, false, 2.0)
			draw_line(lift.position, lift.end, CREAM, 1.5)
			draw_line(Vector2(lift.end.x, lift.position.y), Vector2(lift.position.x, lift.end.y), CREAM, 1.5)
			KeepersKit.ink(self, font, _at(storey, -20, 18.2), "LEVEL %d" % (4 + storey), HORIZONTAL_ALIGNMENT_LEFT, -1, 38, GOLD)
		var tunnel := _box(0, -8, 10.6, 8, 13.0)
		draw_rect(tunnel, Color("123430"))
		draw_rect(tunnel, CREAM, false, 1.5)
		var ten := _box(0, TEN_BOX.position.x, TEN_BOX.position.y, TEN_BOX.end.x, TEN_BOX.end.y)
		draw_rect(ten, Color("1f6a72"))
		draw_rect(ten, CREAM, false, 2.5)
		draw_line(_at(0, 5.5, 15), _at(0, 5.5, 17), CREAM, 2.5)
		KeepersKit.ink(self, font, ten.position + Vector2(ten.size.x + 10, 34), "10", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, CREAM)
		KeepersKit.dry(self)
