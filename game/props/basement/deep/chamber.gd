class_name DeepChamber
extends Prop
## The chamber at the bottom. It is the tower's own lobby, cut in stone. The slab in the
## doorway sinks when all the cornerstones have been read. The stone cab behind it has a
## button for each of their years: it stays where it is, and the windows look out on
## that year when the slab opens again. Each year visited leaves one thing on the
## table, and once all six are there the tower stands in the middle of it. Turned, it
## runs through the years.
## The origin is on the chamber's floor, under the elevator. DeepYears says how the years look.

const SLAB := Vector3(1.2, 2.2, 0.22)
const RIDE := 6.0
const YEARS := DeepYears.ORDER
const MODELS := "res://art/models/deep_chamber/%s.glb"
const TABLE := Vector3(0, 0, 8.0)
const PLACES := 0.60 # From the table's middle to the middle of a year's place.
const PANEL := Vector3(1.15, 1.42, 0.50)
const DAYLIGHT := 2.6 # What the windows shed, for each unit of a year's `light`.
const PASS := 7.0 # Seconds for each year when the tower is turned.

var open := false
var year := "" ## What the windows show. Empty is today, with the lake behind them.
var been: Array[String] = []
var riding := false
var rides := 0
var running := false ## Whether the years pass by themselves.

var _slab: AnimatableBody3D
var _lime: Dictionary[String, MeshInstance3D] = {}
var _panes: ShaderMaterial
var _film: ShaderMaterial
var _air: ShaderMaterial
var _motes: MultiMeshInstance3D
var _lights: Array[OmniLight3D] = []
var _sun: SpotLight3D
var _cab: OmniLight3D
var _disk: StandardMaterial3D
var _buttons: Dictionary[String, MeshInstance3D] = {}
var _dates: Dictionary[String, StandardMaterial3D] = {}
var _places: Dictionary[String, Interactable] = {}
var _things: Dictionary[String, DeepKeepsake] = {}
var _tower: Node3D
var _turner: Interactable
var _hum: AudioStreamPlayer3D
var _outside: AudioStreamPlayer3D
var _ripples := PackedVector4Array()
var _next := 0
var _clock := 0.0
var _last_step := Vector2.ZERO
var _loading: Array[String] = []
var _shown := 0.0 # How much of the year is in the windows.
var _mist := 0.0
var _moved := 0.0 # Seconds the passing thing has been on its way.


func _ready() -> void:
	remember()
	_build_windows()
	_build_film()
	_build_doorway()
	_build_cab()
	_build_table()
	_build_motes()
	for at: Vector3 in [Vector3(-17, 2.6, 5), Vector3(17, 2.6, 5), Vector3(-11, 2.6, 12.5), Vector3(11, 2.6, 12.5)]:
		var light := lamp(at, Color.WHITE, 0.0, 13.0)
		light.distance_fade_begin = 45.0
		light.visible = false
		_lights.append(light)
	_build_sun()
	_hum = loop("loop_deep_chamber", Vector3(0, 2.2, 8), -10.0, 40.0)
	_outside = loop("loop_deep_chamber", Vector3(0, 2.0, 10), -14.0, 60.0)
	_outside.unit_size = 14.0
	_show()


# --- Building

func _build_windows() -> void:
	_panes = ShaderMaterial.new()
	_panes.shader = load("res://game/props/basement/deep/panes.gdshader") as Shader
	_panes.set_shader_parameter(&"floor_height", global_position.y)
	_panes.set_shader_parameter(&"view_eye", global_position + Vector3.UP * DeepYears.EYE)
	for x: float in [-15.85, -11.75, -7.65, 7.65, 11.75, 15.85]:
		_pane(Vector3(x, 1.95, 15.28), PI)
	for z: float in [-1.15, 2.95, 7.05, 11.15]:
		_pane(Vector3(-20.28, 1.95, z), PI / 2.0)
		_pane(Vector3(20.28, 1.95, z), -PI / 2.0)


func _pane(at: Vector3, turn: float) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(3.6, 3.52)
	quad.material = _panes
	var node := part(quad, at)
	node.rotation.y = turn
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Stone bars, as the lobby has bronze ones.
	var bar := pivot(at)
	bar.rotation.y = turn
	rounded(Vector3(0.09, 3.5, 0.16), 0.02, Vector3(0, 0, 0.12), "deep_smooth", bar)
	rounded(Vector3(3.6, 0.07, 0.13), 0.02, Vector3(0, 0.72, 0.12), "deep_smooth", bar)


func _build_film() -> void:
	_film = ShaderMaterial.new()
	_film.shader = load("res://game/props/basement/deep/chamber_film.gdshader") as Shader
	_film.set_shader_parameter(&"stones", load("res://art/textures/deep_ashlar/color.jpg"))
	_film.set_shader_parameter(&"middle", global_position)
	_film.set_shader_parameter(&"view_eye", global_position + Vector3.UP * DeepYears.EYE)
	_film.set_shader_parameter(&"lamps", PackedVector4Array([Vector4(-1.5, 1.92, 1.98, 0.55), Vector4(1.5, 1.92, 1.98, 0.55)]))
	for i: int in 16:
		_ripples.append(Vector4(0, 0, -100, 0))
	var plane := PlaneMesh.new()
	plane.size = Vector2(39.2, 29.2)
	plane.material = _film
	var node := part(plane, Vector3(0, 0.03, 0))
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The nodes of one of the carved models, set down under `parent`.
func _carved(file: String, parent: Node3D, at := Vector3.ZERO, turn := 0.0) -> Node3D:
	var scene := (load(MODELS % file) as PackedScene).instantiate() as Node3D
	parent.add_child(scene)
	scene.position = at
	scene.rotation.y = turn
	return scene


func _build_doorway() -> void:
	_slab = AnimatableBody3D.new()
	_slab.name = "Slab"
	_slab.sync_to_physics = false
	_slab.position = Vector3(0, SLAB.y / 2.0, 1.16)
	add_child(_slab)
	Blocks.add_shape(_slab, "Shape", SLAB, Vector3.ZERO)
	var stone := _carved("slab", _slab)
	for one: String in YEARS:
		_lime[one] = stone.find_child("fill_" + one, true, false) as MeshInstance3D
	var push := handle("Push the stone", Vector3(1.2, 2.2, 0.1), Vector3(0, 0, SLAB.z / 2.0 + 0.05), _on_push, _slab)
	push.name = "Push"
	words("B 10", 0.2, Vector3(0, 2.62, 1.306), Color("2a2723"), "serif_bold")


func _build_cab() -> void:
	var cab := _carved("cab", self)
	_disk = StandardMaterial3D.new()
	_disk.albedo_color = Color("cdb68a")
	_disk.emission_enabled = true
	_disk.emission = Color("ffd9a0")
	(cab.find_child("lamp", true, false) as MeshInstance3D).material_override = _disk
	_cab = lamp(Vector3(0, 2.3, -0.15), Color("ffd9a0"), 0.0, 3.6)
	var panel := _carved("panel", self, PANEL, -PI / 2.0)
	for one: String in YEARS:
		_buttons[one] = panel.find_child("button_" + one, true, false) as MeshInstance3D
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color("2a2014")
		glow.emission_enabled = true
		glow.emission = Color("ff4a00")
		glow.emission_energy_multiplier = 0.0
		_dates[one] = glow
		(panel.find_child("date_" + one, true, false) as MeshInstance3D).material_override = glow
		var press := handle("Press " + one, Vector3(0.36, 0.13, 0.07), Vector3(-0.02, _row(one), 0.075), _on_pressed.bind(one), panel)
		press.name = "Press" + one
	_buttons[""] = panel.find_child("button_worn", true, false) as MeshInstance3D
	var worn := handle("Press the worn button", Vector3(0.36, 0.13, 0.07), Vector3(0, _row(""), 0.075), _on_pressed.bind(""), panel)
	worn.name = "PressWorn"


## Where a year's button is on the panel. The worn one is between 1931 and 2091.
static func _row(one: String) -> float:
	var place := YEARS.find(one)
	if one.is_empty():
		return 0.304
	return 0.456 if place == 5 else -0.456 + place * 0.152


func _build_table() -> void:
	var table := _carved("table", self, TABLE)
	Blocks.add_shape(self, "TableTop", Vector3(1.5, 0.12, 1.5), TABLE + Vector3(0, 0.8, 0))
	Blocks.add_shape(self, "TableFoot", Vector3(1.0, 0.86, 1.0), TABLE + Vector3(0, 0.43, 0))
	for one: String in YEARS:
		var turn := deg_to_rad(210.0 - YEARS.find(one) * 60.0)
		var at := Vector3(cos(turn), 0, -sin(turn)) * PLACES
		var holder := pivot(at + Vector3.UP * 0.823, table)
		holder.name = "Place" + one
		var place := handle("", Vector3(0.3, 0.16, 0.3), Vector3(0, 0.07, 0), _on_place.bind(one), holder)
		_places[one] = place
	_tower = DeepKeepsake.pick(DeepKeepsake.MODELS, "tower")
	table.add_child(_tower)
	_tower.position.y = 0.826
	_turner = handle("Turn the tower", Vector3(0.24, 0.5, 0.24), Vector3(0, 1.1, 0), _on_turned, table)


func _build_motes() -> void:
	_air = ShaderMaterial.new()
	_air.shader = load("res://game/props/basement/deep/motes.gdshader") as Shader
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.035
	quad.material = _air
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = quad
	many.instance_count = 170
	var dice := RandomNumberGenerator.new()
	dice.seed = 1609
	for i: int in many.instance_count:
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(dice.randf_range(-19, 19), dice.randf_range(0, 4.4), dice.randf_range(1.8, 14))))
	_motes = MultiMeshInstance3D.new()
	_motes.multimesh = many
	_motes.custom_aabb = AABB(Vector3(-20, 0, 1), Vector3(40, 5, 14))
	_motes.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_motes)


## Low light that comes in through the windows and lies across the floor.
func _build_sun() -> void:
	_sun = SpotLight3D.new()
	_sun.spot_range = 100.0
	_sun.spot_attenuation = 0.0
	_sun.spot_angle = 24.0
	_sun.spot_angle_attenuation = 0.2
	_sun.light_specular = 0.05
	_sun.light_bake_mode = Light3D.BAKE_DISABLED
	_sun.shadow_enabled = true
	_sun.shadow_bias = 0.05
	_sun.shadow_blur = 1.5
	_sun.visible = false
	add_child(_sun)


# --- The slab and the cab

func _on_push(_player: Player) -> void:
	var read := DeepWaters.of(self).count("stone:")
	if open or riding:
		return
	if read >= DeepCornerstone.ALL:
		_open()
	else:
		sound("deep_tap", Vector3(0, 1.2, 1.3), -8.0, 0.6)
		Captions.say(self, "Six years are cut in it. %s clear enough to read." % ["None is", "One is", "Two are", "Three are", "Four are", "Five are"][read])


func _open() -> void:
	if open:
		return
	open = true
	fact("deep_doorway")
	_slide(-SLAB.y / 2.0 - 0.02, 5.0)
	_light_cab(0.8, 5.0)


func _slide(to: float, seconds: float) -> void:
	sound("deep_slab", Vector3(0, 0.6, 1.2), -2.0)
	create_tween().set_trans(Tween.TRANS_SINE).set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_property(_slab, ^"position:y", to, seconds)


func _light_cab(energy: float, seconds: float) -> void:
	create_tween().tween_property(_cab, ^"light_energy", energy, seconds)


func _is_in_cab(player: Player) -> bool:
	var at := to_local(player.global_position)
	return absf(at.x) < 1.15 and at.z < 0.9 and at.z > -1.35 and absf(at.y) < 1.0


func _on_pressed(player: Player, one: String) -> void:
	if riding or running:
		return
	var button := _buttons[one]
	var press := create_tween()
	press.tween_property(button, ^"position:z", -0.016, 0.08)
	sound("deep_tap", PANEL, -6.0)
	if one == year:
		_glow(year)
		return
	riding = true
	_glow(one)
	_light_cab(1.3, 1.5)
	_slide(SLAB.y / 2.0, 3.0)
	await _wait(3.2)
	if not is_inside_tree():
		return
	if not is_instance_valid(player) or not _is_in_cab(player): # They stepped out as it closed.
		_glow(year)
		_slide(-SLAB.y / 2.0 - 0.02, 3.0)
		await _wait(3.0)
		riding = false
		return
	rides += 1
	fact("deep_ride")
	_ask(one)
	var rumble := loop("loop_ride", Vector3(0, 0.5, 0), -4.0, 12.0)
	rumble.play()
	player.rumble = 0.004
	await _wait(RIDE)
	while is_inside_tree() and not _is_loaded():
		await get_tree().process_frame
	if is_instance_valid(player):
		player.rumble = 0.0
	if not is_inside_tree():
		return
	rumble.queue_free()
	_arrive(one)
	sound("elevator_ding", Vector3(0, 2.2, 0.6), -8.0, 0.72)
	await _wait(0.9)
	if not is_inside_tree():
		return
	_slide(-SLAB.y / 2.0 - 0.02, 3.4)
	_light_cab(0.8, 4.0)
	DeepWaters.of(self).note("ride", rides)
	await _wait(3.4)
	riding = false


## The windows show this year from now on, and it leaves something on the table.
func _arrive(one: String) -> void:
	year = one
	_shown = 0.0 if one.is_empty() else 1.0
	_moved = 0.0
	_take_pictures()
	if not one.is_empty() and one not in been:
		been.append(one)
		fact("deep_year_" + one)
	_show()


func _exit_tree() -> void:
	if riding:
		var player := get_tree().get_first_node_in_group(&"player") as Player
		if player != null:
			player.rumble = 0.0


func _wait(seconds: float) -> void:
	var tween := create_tween()
	tween.tween_interval(seconds)
	await tween.finished


# --- The years outside

## Starts reading a year's pictures on another thread.
func _ask(one: String) -> void:
	_loading.clear()
	if one.is_empty():
		return
	_loading = DeepYears.pictures(one)
	_loading.append("res://art/sounds/loop_deep_year_%s.ogg" % one)
	for path: String in _loading:
		ResourceLoader.load_threaded_request(path)


func _is_loaded() -> bool:
	return _loading.all(func(path: String) -> bool: return ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS)


## Hands the pictures that were asked for to the windows and the water. The last year's are let go.
func _take_pictures() -> void:
	var names: Array[StringName] = [&"view_far", &"view_middle", &"view_near", &"view_mover"]
	for i: int in names.size():
		var picture: Texture2D = null
		if not _loading.is_empty():
			picture = ResourceLoader.load_threaded_get(_loading[i]) as Texture2D
		_panes.set_shader_parameter(names[i], picture)
		if i < 3:
			_film.set_shader_parameter(names[i], picture)
	var heard: Resource = null if _loading.is_empty() else ResourceLoader.load_threaded_get(_loading[-1]) # Held until _dress asks for it.
	_loading.clear()
	_dress()
	heard = null


## Sets everything about the year that doesn't move.
func _dress() -> void:
	if year.is_empty():
		_outside.stop()
		return
	var look := DeepYears.LOOKS[year]
	var ground: Vector3 = look.get("ground", DeepYears.GROUND_DRAWN) + Vector3.ONE * DeepYears.EYE
	for paint: ShaderMaterial in [_panes, _film]:
		paint.set_shader_parameter(&"view_ground", ground)
		paint.set_shader_parameter(&"mist", look.mist)
		paint.set_shader_parameter(&"bright", look.get("bright", 1.0))
	_panes.set_shader_parameter(&"glitter", look.glitter)
	var birds: Dictionary = look.birds
	_panes.set_shader_parameter(&"birds_wide", birds.get("wide", 0.0))
	if not birds.is_empty():
		_panes.set_shader_parameter(&"birds_way", DeepYears.toward(birds.from, birds.high))
		_panes.set_shader_parameter(&"birds_color", birds.color)
	var mover: Dictionary = look.mover
	_panes.set_shader_parameter(&"mover_way", mover.way)
	_panes.set_shader_parameter(&"mover_size", mover.size)
	_panes.set_shader_parameter(&"mover_bob", mover.get("bob", 0.0))
	_panes.set_shader_parameter(&"mover_close", mover.has("train"))
	_panes.set_shader_parameter(&"smoke_color", look.get("smoke_color", Color.GRAY))
	_move(0.0)
	_sun.visible = look.has("sun")
	if look.has("sun"):
		var sun: Dictionary = look.sun
		var from := DeepYears.toward(sun.from, deg_to_rad(sun.high))
		_sun.position = Vector3(0, 1.0, 5.0) + from * 62.0
		_sun.look_at_from_position(_sun.global_position, to_global(Vector3(0, 1.0, 5.0)))
		_sun.light_color = sun.color
	var sound_of := "loop_deep_year_" + year
	_outside.stream = Sounds.stream(sound_of)
	_outside.play()


## Moves the ship, the boat or the train along, with its smoke.
func _move(delta: float) -> void:
	_moved += delta
	var look := DeepYears.LOOKS[year]
	var mover: Dictionary = look.mover
	var way := Vector3(mover.way.x, 0, mover.way.y)
	var at: Vector3 = mover.at
	if mover.has("train"):
		at.z = _train_at(_moved)
	else:
		at += way * (fmod(_moved * mover.speed + mover.run * 0.5, mover.run) - mover.run * 0.5)
	_panes.set_shader_parameter(&"mover_at", to_global(at))
	var smoke := PackedVector4Array()
	var like := PackedVector3Array()
	for plume: Array in look.get("smoke", []):
		var from: Vector4 = plume[0]
		var place := to_global(Vector3(from.x, from.y, from.z))
		smoke.append(Vector4(place.x, place.y, place.z, from.w))
		like.append(plume[1])
	if mover.has("smoke"):
		var funnel: Vector3 = mover.smoke
		var place := to_global(at + way * funnel.x + Vector3.UP * funnel.y)
		smoke.append(Vector4(place.x, place.y, place.z, 0.8))
		like.append(Vector3(funnel.z, 0.5, -1.4))
	_panes.set_shader_parameter(&"smokes", smoke.size())
	smoke.resize(4)
	like.resize(4)
	_panes.set_shader_parameter(&"smoke_at", smoke)
	_panes.set_shader_parameter(&"smoke_like", like)


## The elevated train runs down to its last stop, waits there and goes back.
func _train_at(time: float) -> float:
	const ROUND := 84.0
	var t := fmod(time + 2.0, ROUND)
	var before := fmod(maxf(time - 0.1, 0.0) + 2.0, ROUND)
	if (before < 1.0 and t >= 1.0) or (before < 43.0 and t >= 43.0):
		sound("deep_elevated", Vector3(18, 2, 6), -9.0)
	if t < 22.0: # In from the north, slowing down.
		return lerpf(-230.0, 63.0, 1.0 - pow(1.0 - t / 22.0, 1.7))
	if t < 42.0:
		return 63.0
	if t < 64.0:
		return lerpf(63.0, -230.0, pow((t - 42.0) / 22.0, 1.7))
	return -230.0


# --- The table

func _on_place(player: Player, one: String) -> void:
	var hands := Hands.of(player)
	var thing := _things.get(one) as DeepKeepsake
	if thing != null and thing.get_parent() == _places[one].get_parent():
		thing.get_parent().remove_child(thing)
		_things.erase(one)
		thing.rotation = Vector3.ZERO
		hands.take(thing)
		sound("deep_tap", TABLE + Vector3.UP * 0.9, -16.0, 1.5)
	elif hands.item is DeepKeepsake and (hands.item as DeepKeepsake).year == one:
		_lay(hands.give() as DeepKeepsake)
		sound("deep_tap", TABLE + Vector3.UP * 0.9, -14.0, 1.3)
	_name_places()


func _lay(thing: DeepKeepsake) -> void:
	_places[thing.year].get_parent().add_child(thing)
	thing.transform = Transform3D(Basis.from_euler(DeepKeepsake.KINDS[thing.year][4] * PI / 180.0), Vector3.ZERO)
	_things[thing.year] = thing
	Blocks.light_from_probes(thing)


func _name_places() -> void:
	var carried := Hands.carried(self) as DeepKeepsake
	for one: String in YEARS:
		var title: String = DeepKeepsake.KINDS[one][1].to_lower()
		var prompt := ""
		if _things.has(one):
			prompt = "Take the " + title
		elif carried != null and carried.year == one:
			prompt = "Put the %s back" % title
		_places[one].prompt = prompt
		_places[one].collision_layer = 0 if prompt.is_empty() else Interactable.LAYER


## The years go by, from the first to the last, and then the windows show again what they did.
func _on_turned(_player: Player) -> void:
	if running or riding:
		return
	running = true
	fact("deep_years_run")
	var back := year
	var spin := create_tween()
	spin.tween_property(_tower, ^"rotation:y", _tower.rotation.y + TAU, PASS * 6.0 + 4.0)
	sound("deep_ratchet", TABLE + Vector3.UP, -10.0, 0.6)
	for one: String in YEARS + ([back] as Array[String]):
		_ask(one)
		var veil := create_tween()
		veil.tween_property(self, ^"_mist", 1.0, 1.1)
		if year.is_empty():
			veil.parallel().tween_property(self, ^"_shown", 0.0, 0.2)
		await veil.finished
		while is_inside_tree() and not _is_loaded():
			await get_tree().process_frame
		if not is_inside_tree():
			return
		year = one
		_moved = 0.0
		_take_pictures()
		_glow(one)
		if one.is_empty():
			_shown = 0.0
		elif _shown < 1.0:
			create_tween().tween_property(self, ^"_shown", 1.0, 0.8)
		sound("elevator_ding", TABLE + Vector3.UP * 2.0, -20.0, 0.72)
		var clear := create_tween()
		clear.tween_property(self, ^"_mist", 0.0, 1.4)
		await clear.finished
		if one != back or YEARS.has(back):
			await _wait(PASS - 2.5)
		if not is_inside_tree():
			return
	running = false


# --- Every frame

func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	if not _loading.is_empty() and not riding and not running and _is_loaded(): # After a save was read.
		_take_pictures()
		_shown = 1.0
	var at := to_local(get_viewport().get_camera_3d().global_position)
	var here := at.y < 5.0 and at.y > -2.0 and absf(at.x) < 24.0 and absf(at.z) < 22.0
	if here != _hum.playing:
		_hum.playing = here
		if not year.is_empty():
			_outside.playing = here
	if not here:
		return
	_clock += delta
	if not year.is_empty() and _shown > 0.0:
		_move(delta)
		_panes.set_shader_parameter(&"now", _clock)
	var stepped := Vector2(player.global_position.x, player.global_position.z)
	if stepped.distance_to(_last_step) > 0.8 and to_local(player.global_position).y < 0.3:
		_last_step = stepped
		_ripples[_next] = Vector4(stepped.x, stepped.y, _clock, 0.35)
		_next = (_next + 1) % 16
		_film.set_shader_parameter(&"ripples", _ripples)
		if player.station == null:
			sound("deep_wade", to_local(player.global_position), -26.0, 1.5)
	_film.set_shader_parameter(&"now", _clock)
	_panes.set_shader_parameter(&"now", _clock)
	_light()


func _light() -> void:
	for paint: ShaderMaterial in [_panes, _film]:
		paint.set_shader_parameter(&"shown", _shown)
		paint.set_shader_parameter(&"mist_by", _mist)
	_disk.emission_energy_multiplier = _cab.light_energy * 1.4
	var by := _shown * (1.0 - 0.25 * _mist)
	_motes.visible = by > 0.01
	_sun.visible = by > 0.01 and not year.is_empty() and DeepYears.LOOKS[year].has("sun")
	var sum := Color.BLACK
	for i: int in _lights.size():
		_lights[i].visible = by > 0.01
	if by > 0.01 and not year.is_empty():
		var look := DeepYears.LOOKS[year]
		var tone := (look.tone as Color).lerp(look.mist, _mist)
		for i: int in _lights.size():
			_lights[i].light_color = tone
			_lights[i].light_energy = look.light[i] * by * DAYLIGHT
			sum += tone * (look.light[i] as float) * by * 0.12
		if _sun.visible:
			_sun.light_energy = look.sun.power * by * (1.0 - _mist)
		_air.set_shader_parameter(&"shown", by * (look.motes as float))
		_air.set_shader_parameter(&"tone", look.glow)
	_film.set_shader_parameter(&"light", Vector3(sum.r, sum.g, sum.b))


## Lights the date on the panel that the cab stands at. Its button stays in.
func _glow(one: String) -> void:
	for each: String in YEARS:
		_dates[each].emission_energy_multiplier = 0.9 if each == one else 0.0
	for each: String in _buttons:
		create_tween().tween_property(_buttons[each], ^"position:z", -0.009 if each == one else 0.0, 0.25).set_delay(0.1)


func _show() -> void:
	_slab.position.y = -SLAB.y / 2.0 - 0.02 if open and not riding else SLAB.y / 2.0
	_cab.light_energy = maxf(_cab.light_energy, 0.8) if open else 0.0
	var waters := DeepWaters.of(self)
	for one: String in YEARS:
		_lime[one].visible = not waters.done.has("stone:" + one)
		if one in been and not _things.has(one) and not Hands.has(self, "deep_" + one) and get_tree().get_nodes_in_group(&"loose_things").all(func(node: Node) -> bool: return not (node is Hands.Dropped and (node as Hands.Dropped).item is DeepKeepsake and ((node as Hands.Dropped).item as DeepKeepsake).year == one)):
			_lay(DeepKeepsake.of_year(one))
	_name_places()
	var whole := been.size() == YEARS.size()
	_tower.visible = whole
	_turner.collision_layer = Interactable.LAYER if whole else 0
	if open:
		_glow(year)
	_light()


func _physics_process(_delta: float) -> void:
	if Engine.get_physics_frames() % 30 != 0:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or to_local(player.global_position).y > 3.0 or to_local(player.global_position).y < -2.0:
		return
	_name_places()
	if not open:
		_show()
		var at := to_local(player.global_position)
		if at.z > 1.4 and at.z < 11.0 and absf(at.x) < 10.0 and DeepWaters.of(self).count("stone:") >= DeepCornerstone.ALL:
			_open()


func capture() -> Dictionary:
	return {"open": open, "rides": rides, "year": year, "been": been}


## Older saves have no years, only a dawn in the windows. They come back to today.
func restore(state: Dictionary) -> void:
	open = state.open
	rides = int(state.rides)
	been.assign(state.get("been", []))
	year = state.get("year", "")
	if not year.is_empty():
		_ask(year)
		_dress()
	_show()
