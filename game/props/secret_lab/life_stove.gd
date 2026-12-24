class_name LabLifeStove
extends LabLife
## The bench where Specimen 9's dinner is made: a dish on a hot plate, with a
## thermometer. Put in up to three things, warm it, and carry it to the hatch.

const PLATE := Vector3(-0.35, 1.0, 0.06)
const DIAL := Vector3(-0.78, 1.17, -0.06)
const BUCKET := Vector3(0.62, 0.9, 0.12)
const MOST := 3

var heat := 20.0
var is_on := false

var _dish: LabLifeDish
var _bowl: Interactable
var _knob_handle: Interactable
var _knob: Node3D
var _needle: Node3D
var _ring: MeshInstance3D
var _pilot: MeshInstance3D
var _simmer: AudioStreamPlayer3D
var _drawn_warm := false


func _ready() -> void:
	remember()
	# The hot plate
	rounded(Vector3(0.34, 0.075, 0.32), 0.015, PLATE + Vector3(0, -0.055, 0), "#e4dfcd r0.4")
	cylinder(0.105, 0.012, PLATE + Vector3(0, -0.012, 0), "#26282a r0.5 m0.3")
	_ring = part(Shapes.tube(_coil(), 0.0055, Blocks.material("#3a3532 r0.6"), 6), PLATE + Vector3(0, -0.006, 0))
	_knob = pivot(PLATE + Vector3(0.09, -0.055, 0.164))
	_knob.rotation.x = PI / 2.0
	lathe([Vector2(0, 0), Vector2(0.022, 0), Vector2(0.02, 0.016), Vector2(0, 0.018)], Vector3.ZERO, "#17130f r0.35", _knob)
	box(Vector3(0.004, 0.002, 0.018), Vector3(0, 0.019, -0.008), "#ece4cf r0.6", _knob)
	words("OFF      WARM", 0.011, PLATE + Vector3(0.09, -0.028, 0.1612), INK, "sign")
	_pilot = cylinder(0.006, 0.004, PLATE + Vector3(-0.1, -0.055, 0.162), "#4a3412 r0.3")
	_pilot.rotation.x = PI / 2.0
	# The thermometer: a dial on a stand, with the part that matters painted in
	tube([Vector3(DIAL.x, 0.925, DIAL.z), DIAL], 0.008, "#7f8486 r0.4 m0.8")
	cylinder(0.05, 0.012, Vector3(DIAL.x, 0.92, DIAL.z), "#26282a r0.6")
	var face := pivot(DIAL)
	face.rotation.y = 0.35
	var case_ := lathe([Vector2(0, -0.02), Vector2(0.066, -0.02), Vector2(0.07, -0.01), Vector2(0.07, 0.012), Vector2(0.064, 0.014), Vector2(0.063, 0.006), Vector2(0, 0.006)], Vector3.ZERO, "#b9bcbd r0.35 m0.85", face)
	case_.rotation.x = PI / 2.0
	var disc := cylinder(0.063, 0.002, Vector3(0, 0, 0.007), "#efe8d4 r0.7", face)
	disc.rotation.x = PI / 2.0
	for i: int in 9: # 10 to 90 degrees
		var way := _dial_way(10.0 + i * 10.0)
		var tick := box(Vector3(0.0018, 0.009, 0.001), way * 0.053 + Vector3(0, 0, 0.0085), "#33404e r0.8", face)
		tick.rotation.z = way.angle_to(Vector3.UP) * -signf(way.x)
		if i % 2 == 0:
			words(str(10 + i * 10), 0.011, way * 0.039 + Vector3(0, 0, 0.0088), INK, "typed", face)
	for i: int in 12:
		var way := _dial_way(lerpf(LabLifeFood.WARM, LabLifeFood.HOT, i / 11.0))
		var mark := box(Vector3(0.007, 0.0045, 0.0008), way * 0.0595 + Vector3(0, 0, 0.0084), "#e0b01c r0.6", face)
		mark.rotation.z = way.angle_to(Vector3.UP) * -signf(way.x)
	words("about right", 0.0085, Vector3(0, -0.02, 0.0088), Color("26304a"), "hand", face)
	_needle = pivot(Vector3(0, 0, 0.0105), face)
	box(Vector3(0.0025, 0.05, 0.001), Vector3(0, 0.02, 0), "#1b1b1b r0.5", _needle)
	cylinder(0.005, 0.003, Vector3.ZERO, "#1b1b1b r0.5", _needle).rotation.x = PI / 2.0
	# Clean dishes, and a bucket for what nobody wanted
	for i: int in 4:
		part(LabLifeDish._bowl(), Vector3(-0.04, 0.905 + i * 0.016, -0.12))
	lathe([Vector2(0, 0), Vector2(0.095, 0), Vector2(0.12, 0.2), Vector2(0.126, 0.205), Vector2(0.118, 0.206), Vector2(0.094, 0.012), Vector2(0, 0.012)], BUCKET, "#b9bcbd r0.45 m0.7")
	words("Seconds", 0.028, BUCKET + Vector3(0, 0.12, 0.112), Color("26304a"), "hand")
	_simmer = loop("loop_lab_life_simmer", PLATE, -13.0, 8.0)
	_bowl = handle("", Vector3(0.3, 0.16, 0.3), PLATE + Vector3(0, 0.05, 0), _use_dish)
	_knob_handle = handle("", Vector3(0.16, 0.07, 0.08), PLATE + Vector3(0.05, -0.058, 0.2), func(_player: Player) -> void: _turn(not is_on))
	handle("Scrape it into the bucket", Vector3(0.28, 0.26, 0.28), BUCKET + Vector3(0, 0.12, 0), _scrape)
	_new_dish([], 20.0)
	_turn(false, true)
	set_process(false)


static func _coil() -> PackedVector3Array:
	var path := PackedVector3Array()
	for i: int in 70:
		var angle := i * 0.36
		path.append(Vector3(cos(angle), 0, sin(angle)) * (0.018 + i * 0.00114))
	return path


## Which way the needle points for a temperature, 10 degrees at the lower left.
static func _dial_way(degrees: float) -> Vector3:
	return Vector3.UP.rotated(Vector3.BACK, deg_to_rad(lerpf(130.0, -130.0, clampf((degrees - 10.0) / 80.0, 0.0, 1.0))))


func capture() -> Variant:
	return {"foods": _dish.foods, "heat": heat}


func restore(state: Variant) -> void:
	heat = float((state as Dictionary).get("heat", 20.0))
	_new_dish((state as Dictionary).get("foods", []), heat)
	set_process(heat > 20.5)


func foods() -> Array[String]:
	return _dish.foods


func _new_dish(what: Array, warmth: float) -> void:
	if _dish != null:
		_dish.queue_free()
	_dish = LabLifeDish.new(what, warmth)
	_dish.position = PLATE
	add_child(_dish)
	Blocks.light_from_probes(_dish)
	_describe()


func _describe() -> void:
	_drawn_warm = _dish.heat >= LabLifeFood.WARM
	_bowl.prompt = "Take the dish" if not _dish.foods.is_empty() else "The dish is empty"


func _use_dish(player: Player) -> void:
	var held := Hands.carried(self)
	if held != null and String(held.id).begins_with("food:"):
		var id := String(held.id).trim_prefix("food:")
		if _dish.foods.size() >= MOST:
			say("It is full. Three things is plenty.")
			return
		if id in _dish.foods:
			say("There is some of that in it already.")
			return
		Hands.of(player).discard()
		_dish.foods.append(id)
		_dish.heat = heat
		_dish.describe_food()
		Blocks.light_from_probes(_dish)
		_describe()
		noise("lab_life_pour_dry" if String(LabLifeFood.FOODS[id][2]).contains("c") else "lab_life_pour_wet", PLATE, -6.0, randf_range(0.95, 1.08), 0.7)
		say(LabLifeFood.names(_dish.foods) + ".")
		return
	if held is LabLifeDish:
		if not _dish.foods.is_empty():
			say("There is a dish on it already.")
			return
		var back := Hands.of(player).give() as LabLifeDish
		_new_dish(back.foods, maxf(back.heat, heat))
		heat = _dish.heat
		back.queue_free()
		sound("lab_life_can", PLATE, -12.0)
		set_process(true)
		return
	if _dish.foods.is_empty():
		say("Something from the shelves goes in first. It is not fussy. It is a little fussy.")
		return
	var taken := LabLifeDish.new(_dish.foods, heat)
	Hands.of(player).take(taken)
	sound("lab_life_can", PLATE, -12.0, 1.2)
	_new_dish([], heat)


func _scrape(player: Player) -> void:
	var held := Hands.carried(self)
	if held is LabLifeDish and not (held as LabLifeDish).foods.is_empty():
		Hands.of(player).discard()
	elif held != null and String(held.id).begins_with("food:"):
		Hands.of(player).discard()
	elif held == null and not _dish.foods.is_empty():
		_new_dish([], heat)
	else:
		say("The bucket goes to Sgt. Dell. He says nothing is wasted.")
		return
	noise("lab_life_pour_wet", BUCKET, -8.0, 0.8)


func _turn(now: bool, instant := false) -> void:
	is_on = now
	_knob_handle.prompt = "Turn off the hot plate" if now else "Turn on the hot plate"
	_ring.set_surface_override_material(0, Blocks.material("#e2582a g1.4" if now else "#3a3532 r0.6"))
	_pilot.material_override = Blocks.material("#ffb347 g2" if now else "#4a3412 r0.3")
	if instant:
		_knob.rotation.z = -0.5 if not now else 0.7
		return
	create_tween().tween_property(_knob, ^"rotation:z", 0.7 if now else -0.5, 0.15)
	sound("click", PLATE, -10.0, 0.7)
	if now:
		set_process(true)
	else:
		_simmer.stop()


func _process(delta: float) -> void:
	if is_on and away() > 9.0: # Nobody leaves a hot plate on here.
		_turn(false)
	heat = move_toward(heat, 78.0 if is_on else 20.0, delta * (5.0 if is_on else 1.6))
	_dish.heat = heat
	_needle.rotation.z = lerpf(_needle.rotation.z, deg_to_rad(lerpf(130.0, -130.0, clampf((heat - 10.0) / 80.0, 0.0, 1.0))), minf(delta * 8.0, 1.0))
	var is_warm := heat >= LabLifeFood.WARM
	if is_warm != _drawn_warm:
		_dish.describe_food()
		_describe()
	var should := is_on and is_warm and not _dish.foods.is_empty()
	if should != _simmer.playing:
		if should:
			_simmer.play()
		else:
			_simmer.stop()
	if not is_on and heat <= 20.0:
		set_process(false)
