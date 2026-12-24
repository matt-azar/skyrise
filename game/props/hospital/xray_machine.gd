class_name HospitalXrayMachine
extends HospitalXrayProp
## The X-ray machine: a table with a plate of blue glass, and a tube on a column that
## rides along a rail, over the table or round to the upright stand. A cassette goes in
## the drawer under the plate. The rays come on from the desk in the booth, or by a cord
## that waits three seconds, for those who are their own patient.

signal began
signal ended(subject: String)
## The tube was swung round, or its settings were changed.
signal changed

const GROUP := &"hospital_xray_machine"
const KV: Array[int] = [40, 50, 60, 70, 80, 90, 100]
const MA: Array[int] = [25, 50, 100, 200]
const SECONDS: Array[float] = [0.05, 0.1, 0.2, 0.4, 0.8, 1.6]
const PLATE := 0.803
const RAIL := -0.62
const HIGH := 1.70 # Where the tube hangs over the table.
const ACROSS := 1.42 # Where the column stands to aim at the upright plate.
const OVER := {"hand": "Hold still.", "chest": "Breathe in. Hold it."}

var kv := 2
var ma := 1
var seconds := 3
var target := "table"
var aim := Vector2.ZERO # Meters from the middle of the plate.
var busy := false
var on_plate: Held
## The cassettes in the drawer and in the stand: null, or the film in it.
var cassettes: Dictionary = {"table": {}, "stand": null}
## Who is in front of a plate, by plate: "hand" or "chest".
var visitors: Dictionary = {}

var _carriage: Node3D
var _head: Node3D
var _weight: Node3D
var _light: Node3D
var _light_paint: StandardMaterial3D
var _drawer: Node3D
var _tray: Node3D
var _plate: Interactable
var _slot: Interactable
var _hand: PropStation
var _tube: PropStation
var _shadow: MeshInstance3D
var _glow: MeshInstance3D
var _rotor: AudioStreamPlayer3D
var _beam: AudioStreamPlayer3D
var _hot: StandardMaterial3D
var _move: Tween


static func near(node: Node) -> HospitalXrayMachine:
	return node.get_tree().get_first_node_in_group(&"hospital_xray_machine") as HospitalXrayMachine if node.is_inside_tree() else null


func _ready() -> void:
	add_to_group(GROUP)
	_build_column()
	_build_light()
	_drawer = pivot(Vector3.ZERO)
	rounded(Vector3(0.50, 0.066, 0.014), 0.006, Vector3(0, 0.665, 0.351), CHROME, _drawer)
	rounded(Vector3(0.16, 0.018, 0.03), 0.008, Vector3(0, 0.665, 0.372), BLUE, _drawer)
	_tray = pivot(Vector3(0, 0.655, 0.0), _drawer)
	_plate = handle("", Vector3(0.52, 0.2, 0.46), Vector3(0, PLATE + 0.10, 0.03), _touch_plate)
	_slot = handle("", Vector3(0.54, 0.12, 0.10), Vector3(0, 0.665, 0.37), func(player: Player) -> void: swap_cassette("table", player))
	_hand = station("Put your hand on the plate", "", Vector3(0.52, 0.2, 0.46), Vector3(0, PLATE + 0.10, 0.03), Vector3(0, 1.62, 0.52), Vector3(0, PLATE, -0.01))
	_hand.name = "HandStation"
	_hand.field_of_view = 58.0
	_hand.pressed.connect(_hand_key)
	_hand.began.connect(_hand_down)
	_hand.finished.connect(_hand_up)
	_tube = station("Move the tube", "", Vector3(0.62, 0.34, 0.36), Vector3(0, HIGH, 0.06), Vector3(-0.75, 1.75, 1.15), Vector3(0.05, 0.92, -0.05))
	_tube.name = "TubeStation"
	_tube.pressed.connect(_tube_key)
	_tube.began.connect(func() -> void: _tube.say_hint(_tube_hint()))
	_glow = film_glow("empty", 0.37, self)
	_glow.rotation.x = -PI / 2.0
	_glow.position = Vector3(0, PLATE + 0.05, 0)
	_glow.visible = false
	_shadow = film_shadow("hand", 0.37, self)
	_shadow.rotation.x = -PI / 2.0
	_shadow.position = Vector3(0, PLATE + 0.004, 0)
	_shadow.visible = false
	_rotor = loop("loop_hospital_xray_rotor", Vector3(0, HIGH, 0), -8.0, 18.0)
	_beam = loop("loop_hospital_xray_beam", Vector3(0, HIGH, 0), -7.0, 18.0)
	set_process(false)
	Hospital.listen_to(_head, "loop_hospital_xray_transformer", "It is thinking of a number, and the number is sixty.")
	remember()
	_show_cassette()
	watch_hands()


func _build_column() -> void:
	_carriage = pivot(Vector3(0, 0, RAIL))
	rounded(Vector3(0.34, 0.10, 0.24), 0.03, Vector3(0, 0.085, 0), MILK, _carriage)
	rounded(Vector3(0.30, 0.09, 0.20), 0.02, Vector3(0, 3.36, 0), MILK, _carriage)
	cylinder(0.055, 3.24, Vector3(0, 1.73, 0), CHROME, _carriage)
	for side: float in [-1.0, 1.0]:
		cylinder(0.011, 3.2, Vector3(side * 0.095, 1.73, -0.045), CHROME, _carriage)
	for i: int in 24: # The scale, in inches, of course.
		box(Vector3(0.03 if i % 4 == 0 else 0.016, 0.003, 0.002), Vector3(0, 0.9 + i * 0.06, 0.0555), "#17307f r0.22", _carriage)
	_weight = pivot(Vector3(0, 1.4, -0.10), _carriage)
	rounded(Vector3(0.24, 0.52, 0.07), 0.02, Vector3.ZERO, MILK, _weight)
	rounded(Vector3(0.245, 0.02, 0.075), 0.004, Vector3(0, 0.12, 0), BLUE, _weight)
	words("84 LB", 0.035, Vector3(0, -0.05, -0.0365), Color("17307f"), "sign", _weight).rotation.y = PI
	for side: float in [-1.0, 1.0]:
		cylinder(0.05, 0.03, Vector3(side * 0.07, 3.24, -0.06), CHROME, _carriage).rotation.z = PI / 2.0
		cylinder(0.0025, 1.6, Vector3(side * 0.07, 2.45, -0.10), "#3a3634 r0.5 m0.4", _carriage)
	_head = pivot(Vector3(0, HIGH, 0), _carriage)
	rounded(Vector3(0.19, 0.24, 0.17), 0.03, Vector3(0, 0, 0), MILK, _head) # The collar on the column
	rounded(Vector3(0.195, 0.014, 0.175), 0.004, Vector3(0, 0.06, 0), BLUE, _head)
	for turn: float in [0.0, PI / 2.0]:
		var spoke := rounded(Vector3(0.012, 0.20, 0.012), 0.005, Vector3(0.135, -0.01, 0), CHROME, _head)
		spoke.rotation.x = turn
	cylinder(0.105, 0.012, Vector3(0.135, -0.01, 0), DARK, _head).rotation.z = PI / 2.0
	cylinder(0.034, 0.40, Vector3(0, 0, 0.27), CHROME, _head).rotation.x = PI / 2.0
	var tube_arm := pivot(Vector3(0, 0, 0.62), _head)
	tube_arm.name = "Tube"
	# The housing: an enameled barrel with a chrome cap at each end, lying along x.
	var barrel: Array[Vector2] = [Vector2(0, 0), Vector2(0.050, 0.0), Vector2(0.074, 0.02), Vector2(0.080, 0.07), Vector2(0.080, 0.13), Vector2(0.105, 0.16), Vector2(0.112, 0.20), Vector2(0.112, 0.34), Vector2(0.105, 0.38), Vector2(0.080, 0.41), Vector2(0.080, 0.47), Vector2(0.074, 0.52), Vector2(0.050, 0.54), Vector2(0, 0.54)]
	lathe(barrel, Vector3(0.27, 0, 0), MILK, tube_arm).rotation.z = PI / 2.0
	for x: float in [-0.145, 0.145]:
		cylinder(0.084, 0.018, Vector3(x, 0, 0), CHROME, tube_arm).rotation.z = PI / 2.0
	for x: float in [-0.085, 0.085]:
		cylinder(0.114, 0.012, Vector3(x, 0, 0), BLUE, tube_arm).rotation.z = PI / 2.0
	words("HALE  No. 4", 0.026, Vector3(0, 0.02, 0.1135), Color("17307f"), "sign", tube_arm)
	# The collimator, its knobs and the bellows above it
	cylinder(0.062, 0.05, Vector3(0, -0.125, 0), CHROME, tube_arm)
	rounded(Vector3(0.19, 0.12, 0.17), 0.018, Vector3(0, -0.205, 0), MILK, tube_arm)
	rounded(Vector3(0.195, 0.012, 0.175), 0.004, Vector3(0, -0.165, 0), CHROME, tube_arm)
	box(Vector3(0.12, 0.004, 0.12), Vector3(0, -0.2665, 0), "#fff2c8 g2.2", tube_arm)
	for x: float in [-0.05, 0.05]:
		cylinder(0.016, 0.022, Vector3(x, -0.205, 0.094), DARK, tube_arm).rotation.x = PI / 2.0
	for side: float in [-1.0, 1.0]: # Handlebars
		tube([Vector3(side * 0.12, -0.18, 0.08), Vector3(side * 0.18, -0.18, 0.13), Vector3(side * 0.18, -0.12, 0.17), Vector3(side * 0.18, 0.05, 0.17)], 0.010, CHROME, tube_arm)
		cylinder(0.015, 0.11, Vector3(side * 0.18, 0.02, 0.17), DARK, tube_arm)
		# High-tension cables, up to the rail
		tube([Vector3(side * 0.25, 0.0, 0.0), Vector3(side * 0.33, 0.03, -0.02), Vector3(side * 0.37, 0.20, -0.10), Vector3(side * 0.33, 0.62, -0.34), Vector3(side * 0.22, 1.15, -0.50), Vector3(side * 0.15, 1.58, -0.58)], 0.017, "#1c1a19 r0.8", tube_arm)
	_hot = (Blocks.paint("#ff2a14 r0.3 g0.0").duplicate()) as StandardMaterial3D
	var eye := ball(0.014, Vector3(0.05, -0.02, 0.112), "#ff2a14 r0.3", tube_arm)
	eye.material_override = _hot


func _build_light() -> void:
	_light = pivot(Vector3(0, PLATE + 0.001, 0))
	_light_paint = StandardMaterial3D.new()
	_light_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_light_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_light_paint.albedo_color = Color(1.0, 0.93, 0.72, 0.42)
	var field := QuadMesh.new()
	field.size = Vector2(0.30, 0.375)
	field.material = _light_paint
	var shown := part(field, Vector3.ZERO, _light)
	shown.rotation.x = -PI / 2.0
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for across: Vector3 in [Vector3(0.30, 0.001, 0.002), Vector3(0.002, 0.001, 0.375)]:
		box(across, Vector3(0, 0.001, 0), "#2a1c10 r0.8", _light).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# What is in front of the plate ---------------------------------------------------------

## The film id of whatever the rays would pass through now.
func subject() -> String:
	if visitors.has(target):
		return visitors[target]
	if target == "table" and on_plate != null:
		return id_of(on_plate)
	return "empty"


static func id_of(item: Held) -> String:
	var id := String(item.id)
	if id.begins_with(HospitalXrayThings.THING):
		return id.trim_prefix(HospitalXrayThings.THING)
	return HospitalXraySnapshot.id_of(item)


func _touch_plate(player: Player) -> void:
	var item := Hands.carried(self)
	if item != null and String(item.id) == HospitalXrayThings.CASSETTE:
		swap_cassette("table", player)
	elif item != null:
		var before := on_plate
		if before != null:
			remove_child(before)
			on_plate = null
		Hands.of(player).give()
		lay(item)
		sound("hospital_xray_drop", Vector3(0, PLATE, 0), -5.0)
		if before != null:
			Hands.of(player).take(before)
	elif on_plate != null:
		var item_back := on_plate
		remove_child(item_back)
		on_plate = null
		Hands.of(player).take(item_back)
		sound("hospital_xray_rustle", Vector3(0, PLATE, 0), -8.0)
	hands_changed()


## Puts something on the plate, on its back, for the tube to look down on.
func lay(item: Held) -> void:
	on_plate = item
	if item.get_parent() != null:
		item.get_parent().remove_child(item)
	add_child(item)
	item.visible = true
	item.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, PLATE + item.size.z / 2.0, item.size.y / 2.0))
	Blocks.light_from_probes(item)
	if not String(item.id).begins_with(HospitalXrayThings.THING):
		HospitalXraySnapshot.take(self, item)
	hands_changed()


func hands_changed() -> void:
	if _plate == null:
		return
	var item := Hands.carried(self)
	var is_cassette := item != null and String(item.id) == HospitalXrayThings.CASSETTE
	var is_free := item == null and on_plate == null
	offer(_plate, not is_free and _hand.player == null)
	offer(_hand, is_free or _hand.player != null)
	if is_cassette:
		_plate.prompt = "Put the cassette under the plate"
	elif item != null:
		_plate.prompt = "Put it on the plate" if on_plate == null else "Swap it with what is on the plate"
	elif on_plate != null:
		_plate.prompt = "Take the " + on_plate.title.to_lower()
	_slot.prompt = slot_prompt("table")
	changed.emit()


# Cassettes ------------------------------------------------------------------------------

func slot_prompt(place: String) -> String:
	if held_id() == HospitalXrayThings.CASSETTE:
		return "Put the cassette in" if cassettes[place] == null else "Swap the cassettes"
	return "Take the cassette out" if cassettes[place] != null else "The cassette goes in here"


func swap_cassette(place: String, player: Player) -> void:
	var item := Hands.carried(self)
	var carries := item != null and String(item.id) == HospitalXrayThings.CASSETTE
	var inside: Variant = cassettes[place]
	if not carries and inside == null:
		Captions.say(self, "Empty. There are cassettes in the rack by the wall.")
		return
	if busy:
		return
	cassettes[place] = null
	if carries:
		cassettes[place] = HospitalXrayThings.film_of(item)
		Hands.of(player).discard()
	if inside != null:
		Hands.of(player).take(HospitalXrayThings.cassette(inside))
	sound("hospital_xray_cassette", Vector3(0, 0.66, 0.3) if place == "table" else Vector3(ACROSS, 1.3, 0), -5.0)
	_show_cassette()
	if place == "table":
		var tween := create_tween()
		tween.tween_property(_drawer, "position:z", 0.16, 0.14)
		tween.tween_property(_drawer, "position:z", 0.0, 0.25).set_trans(Tween.TRANS_BACK).set_delay(0.12)
	hands_changed()


func _show_cassette() -> void:
	for old: Node in _tray.get_children():
		old.queue_free()
	if cassettes.table != null:
		var shown := HospitalXrayThings.cassette_model(cassettes.table)
		shown.rotation.x = -PI / 2.0
		shown.position.z = 0.2
		_tray.add_child(shown)


# The rays -------------------------------------------------------------------------------

func mas() -> float:
	return MA[ma] * SECONDS[seconds]


## How a film of this comes out at these settings.
func look_for(id: String) -> Dictionary:
	var about := HospitalXrayFilm.info(id)
	var right_kv := float(about.get("kv", 60))
	var stops := log(mas() / float(about.get("mas", 20))) / log(2.0) + 3.2 * log(KV[kv] / right_kv) / log(2.0)
	var moved := [0.0, 0.0]
	if target == "table" and aim.length() > 0.02:
		moved = [snappedf(-aim.x / 0.37, 0.001), snappedf(-aim.y / 0.46, 0.001)]
	return {"stops": snappedf(clampf(stops, -6.0, 6.0), 0.01), "contrast": snappedf(clampf(sqrt(right_kv / KV[kv]), 0.7, 1.4), 0.01), "aim": moved}


## Runs up, takes the picture and runs down. Anybody may await it.
func expose() -> void:
	if busy:
		return
	busy = true
	var id := subject()
	began.emit()
	sound("hospital_xray_relay", Vector3(0, HIGH, 0), -3.0)
	_rotor.pitch_scale = 0.55
	_rotor.play()
	create_tween().tween_property(_rotor, "pitch_scale", 1.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(1.15, false).timeout
	if visitors.has(target) or id == "hand" or id == "chest": # Still there?
		id = subject()
	sound("hospital_xray_clunk", Vector3(0, HIGH, 0), 0.0)
	_beam.pitch_scale = 0.9 + KV[kv] / 500.0
	_beam.play()
	_hot.emission_enabled = true
	_hot.emission = Color("ff2a14")
	_hot.emission_energy_multiplier = 3.0
	if target == "table":
		(_glow.mesh as QuadMesh).material.set(&"shader_parameter/tau", HospitalXrayFilm.texture(id))
		(_glow.mesh as QuadMesh).material.set(&"shader_parameter/aim", Vector2(aim.x / 0.37, aim.y / 0.46))
		_glow.position.y = PLATE + 0.012 + (on_plate.size.z if on_plate != null else 0.0)
		_glow.visible = true
		_shine(0.35 + 0.65 * clampf(KV[kv] / 80.0, 0.0, 1.0))
	await get_tree().create_timer(maxf(SECONDS[seconds], 0.35) + 0.5, false).timeout
	_beam.stop()
	_hot.emission_energy_multiplier = 0.0
	sound("hospital_xray_relay", Vector3(0, HIGH, 0), -4.0, 0.9)
	_mark(id)
	var after := create_tween()
	after.tween_method(_shine, 0.8, 0.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	after.tween_callback(func() -> void: _glow.visible = false)
	create_tween().tween_property(_rotor, "pitch_scale", 0.4, 1.6)
	busy = false
	ended.emit(id)
	hands_changed()
	await get_tree().create_timer(1.6, false).timeout
	if not busy:
		_rotor.stop()


func _shine(level: float) -> void:
	((_glow.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter(&"level", level)


## Writes the picture on the film, and tells the visitor what became of it.
func _mark(id: String) -> void:
	var film: Variant = cassettes[target]
	var hospital := Hospital.of(self)
	if id in ["hand", "chest"] and hospital != null and hospital.result("xray").is_empty():
		hospital.record("xray", "Taken. It is still waiting in the dark")
	if film == null:
		Captions.say(self, "A good look, but no cassette was in. Nothing was kept.")
		return
	if not (film as Dictionary).is_empty(): # Used already.
		film.look["stops"] = minf(float(film.look.get("stops", 0.0)) + 1.5, 6.0)
		Captions.say(self, "That film was used already. Now it is used twice.")
		return
	cassettes[target] = {"id": id, "look": look_for(id)}
	_show_cassette()
	var place := "under the plate" if target == "table" else "in the stand"
	Captions.say(self, "Taken: %s. The cassette %s goes to the darkroom." % [HospitalXrayFilm.title(id).to_lower() if id != "ivy" else "Ivy", place])
	Facts.announce(&"device_used", "hospital_xray")


# The visitor's own hand -----------------------------------------------------------------

func _hand_down() -> void:
	if target != "table":
		swing("table")
	visitors["table"] = "hand"
	_shadow.visible = true
	sound("hospital_xray_drop", Vector3(0, PLATE, 0), -14.0, 1.4)
	_hand.say_hint("[E]  Pull the cord, then keep still     The desk is set to %d kV, %d mA, %s s" % [KV[kv], MA[ma], str(SECONDS[seconds])])


func _hand_up() -> void:
	visitors.erase("table")
	_shadow.visible = false
	hands_changed()


func _hand_key(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact"):
		_cord(_hand)


## A clockwork delay, for people who have nobody to stand at the desk.
func _cord(from: PropStation) -> void:
	if busy or from.player == null or bool(from.get_meta(&"waiting", false)):
		return
	from.set_meta(&"waiting", true)
	from.say_hint(OVER.get(visitors.get(target, ""), "Hold still."))
	sound("hospital_xray_clip", Vector3(0, HIGH, 0), -4.0)
	for tick: int in 3:
		await get_tree().create_timer(0.6, false).timeout
		sound("hospital_xray_tock", Vector3(0, HIGH, 0), -2.0, 1.0 + tick * 0.12)
	from.set_meta(&"waiting", false)
	if from.player == null:
		return
	await expose()
	if from.player != null:
		from.say_hint("That was it. You may breathe.     [E]  Again")


## For the stand's own station.
func pull_cord(from: PropStation) -> void:
	_cord(from)


# Moving the tube --------------------------------------------------------------------------

func _tube_hint() -> String:
	return "[A] [D] [W] [S]  Slide it     [E]  Swing it to the " + ("stand" if target == "table" else "table") + "     [Space]  Center it"


func _tube_key(event: InputEvent) -> void:
	if busy:
		return
	if event is InputEventKey and event.is_pressed() and (event as InputEventKey).physical_keycode == KEY_SPACE:
		aim = Vector2.ZERO
		sound("hospital_xray_clip", Vector3(0, HIGH, 0), -5.0)
		_place(0.4)
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"fire"):
		swing("stand" if target == "table" else "table")
	elif way(event) != Vector2i.ZERO and target == "table":
		var step := way(event)
		aim = (aim + Vector2(step.x, -step.y) * 0.03).clamp(Vector2(-0.24, -0.15), Vector2(0.24, 0.15))
		sound("hospital_xray_tock", Vector3(0, HIGH, 0), -9.0)
		_place(0.12)
	_tube.say_hint(_tube_hint())


func swing(to: String) -> void:
	if to == target:
		return
	target = to
	sound("hospital_xray_drawer", Vector3(0, HIGH, 0), -3.0, 0.8)
	_place(1.0)
	changed.emit()


func _place(time: float) -> void:
	var is_table := target == "table"
	_light.visible = is_table
	_light.position = Vector3(aim.x, PLATE + 0.001, aim.y)
	var x := aim.x if is_table else ACROSS
	var high := HIGH if is_table else 1.34
	var goals: Array[Array] = [[_carriage, "position:x", x], [_head, "position:y", high], [_weight, "position:y", 3.05 - high], [_head.get_node(^"Tube"), "rotation:z", 0.0 if is_table else PI / 2.0], [_head.get_node(^"Tube"), "position:z", 0.62 + (aim.y if is_table else 0.0)]]
	if _move != null:
		_move.kill()
	if time <= 0.0:
		for goal: Array in goals:
			(goal[0] as Node).set_indexed(NodePath(String(goal[1])), goal[2])
		return
	_move = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for goal: Array in goals:
		_move.tween_property(goal[0], NodePath(String(goal[1])), goal[2], time)


func capture() -> Dictionary:
	return {"kv": kv, "ma": ma, "seconds": seconds, "target": target, "aim": [aim.x, aim.y], "cassettes": cassettes, "plate": HospitalXrayThings.write(on_plate), "snapshots": HospitalXraySnapshot.capture()}


func restore(state: Dictionary) -> void:
	HospitalXraySnapshot.restore(state.get("snapshots", {}))
	kv = clampi(int(state.get("kv", kv)), 0, KV.size() - 1)
	ma = clampi(int(state.get("ma", ma)), 0, MA.size() - 1)
	seconds = clampi(int(state.get("seconds", seconds)), 0, SECONDS.size() - 1)
	target = String(state.get("target", target))
	var saved_aim: Array = state.get("aim", [0.0, 0.0])
	aim = Vector2(float(saved_aim[0]), float(saved_aim[1]))
	var saved: Dictionary = state.get("cassettes", cassettes)
	cassettes = {"table": saved.get("table"), "stand": saved.get("stand")}
	if on_plate != null:
		on_plate.queue_free()
		on_plate = null
	var item := HospitalXrayThings.make(state.get("plate", {}))
	if item != null:
		lay(item)
	_place(0.0)
	_show_cassette()
	hands_changed()
