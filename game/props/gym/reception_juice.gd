class_name GymJuiceBar
extends Prop
## The juice bar. Fruit goes in the blender and the blender runs; oranges go
## under the press. Carry a glass to take any of it away.

const Pieces := preload("res://game/props/mall/pieces.gd")
const TOP := 1.05
const FRUIT: Dictionary[String, Dictionary] = {
	"orange": {"tint": Color("f08a1c"), "paint": "#ee8f25 r0.55", "size": Vector3(0.075, 0.075, 0.075)},
	"banana": {"tint": Color("f3dc8a"), "paint": "#efc93a r0.5", "size": Vector3(0.034, 0.034, 0.16)},
	"strawberry": {"tint": Color("e0384a"), "paint": "#cf2233 r0.4", "size": Vector3(0.036, 0.044, 0.036)},
	"blueberry": {"tint": Color("5b3a8c"), "paint": "#3b4a86 r0.6", "size": Vector3(0.018, 0.018, 0.018)},
	"lime": {"tint": Color("a9cf4a"), "paint": "#6da23a r0.45", "size": Vector3(0.055, 0.05, 0.055)},
}
const BLENDER := Vector3(0.62, TOP, 0.0)
const PRESS := Vector3(1.16, TOP, 0.0)
const MOST := 6
const SECONDS := 3.2
const GLASSFUL := 7.0 # Ounces.
const JAR := 0.115 # Height of the jar's inside floor.

var fruit: Array[String] = []
var ice_in_jar := 0
var servings := 0
var tint := Color.WHITE
var mix_name := ""
var running := false

var _jar: Node3D
var _whole: Node3D
var _juice: MeshInstance3D
var _paint: StandardMaterial3D
var _hum: AudioStreamPlayer3D
var _switch: Interactable
var _lever: Node3D
var _stream: MeshInstance3D
var _pressing := false


func _ready() -> void:
	_build_bowls()
	_build_blender()
	_build_press()
	_build_glasses()
	set_process(false)


# --- Building


func _build_bowls() -> void:
	var made := BowlingAssembly.new()
	var ids := FRUIT.keys()
	for i: int in ids.size():
		var at := Vector3(-1.0 + i * 0.27, TOP, 0.04)
		made.lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.11, 0.055), Vector2(0.117, 0.075), Vector2(0.11, 0.075), Vector2(0.1, 0.055), Vector2(0.055, 0.012), Vector2(0, 0.012)], at, "#f5f2ea r0.25", Vector3.ZERO, 24)
		var id: String = ids[i]
		var size: Vector3 = FRUIT[id].size
		var many: int = {"orange": 5, "banana": 4, "strawberry": 13, "blueberry": 44, "lime": 7}[id]
		for j: int in many:
			var around := j * 2.4
			var out := 0.085 * sqrt(float(j % maxi(many * 2 / 3, 1)) / many) * (1.0 - size.x * 4.0)
			var up := 0.045 + (0.034 if j >= many * 2 / 3 else 0.0) * clampf(size.y / 0.04, 0.6, 1.5)
			if id == "banana":
				made.whole(_fruit(id), Transform3D(Basis.from_euler(Vector3(0, (j % 3) * 0.12 - 0.12, (j - 1.5) * -0.24)), at + Vector3(-0.045 + j * 0.03, 0.062 + 0.012 * (j % 2), 0)))
			else:
				made.whole(_fruit(id), Transform3D(Basis.from_euler(Vector3(j * 0.7, j * 1.2, 0)), at + Vector3(cos(around) * out, up, sin(around) * out)))
		made.text(id.to_upper(), 0.036, Vector3(at.x, TOP + 0.0012, 0.21), GymClub.INK, "bold", Vector3(-90, 0, 0))
		handle("Add " + ("an orange" if id == "orange" else "a " + id if id != "blueberry" else "blueberries"), Vector3(0.25, 0.18, 0.26), at + Vector3(0, 0.09, 0.02), func(_player: Player) -> void: add_fruit(id))
	# The ice
	var bucket := Vector3(-1.32, TOP, 0.04)
	made.lathe([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.095, 0.15), Vector2(0.1, 0.155), Vector2(0.09, 0.15), Vector2(0.072, 0.012), Vector2(0, 0.012)], bucket, GymReception.CHROME)
	for j: int in 16:
		made.rounded(Vector3.ONE * 0.032, 0.005, bucket + Vector3(cos(j * 2.4) * 0.066 * sqrt(j / 16.0), 0.125 + 0.014 * (j % 3), sin(j * 2.4) * 0.066 * sqrt(j / 16.0)), "#dff0f6 r0.08", Vector3(j * 31.0, j * 57.0, j * 13.0))
	made.text("ICE", 0.036, Vector3(bucket.x, TOP + 0.0012, 0.21), GymClub.INK, "bold", Vector3(-90, 0, 0))
	handle("Add ice", Vector3(0.22, 0.22, 0.24), bucket + Vector3(0, 0.11, 0.02), _add_ice)
	part(made.build(), Vector3.ZERO)


## One fruit about its middle, a banana along Z.
static func _fruit(id: String) -> Mesh:
	return Pieces.of("gym_things", id.capitalize())


func _build_blender() -> void:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(0.095, 0), Vector2(0.095, 0.02), Vector2(0.078, 0.085), Vector2(0.066, 0.1), Vector2(0, 0.1)], BLENDER, GymClub.COBALT, Vector3.ZERO, 28)
	made.lathe([Vector2(0.0665, 0), Vector2(0.0665, 0.012)], BLENDER + Vector3(0, 0.097, 0), GymReception.CHROME)
	made.text("GALE", 0.03, BLENDER + Vector3(0, 0.062, 0.087), GymClub.WHITE, "round", Vector3(-14, 0, 0))
	made.cylinder(0.013, 0.012, BLENDER + Vector3(0, 0.028, 0.095), GymReception.CHROME, Vector3(90, 0, 0))
	part(made.build(), Vector3.ZERO)
	_jar = pivot(BLENDER)
	_whole = pivot(Vector3.ZERO, _jar)
	_paint = StandardMaterial3D.new()
	_paint.roughness = 0.15
	_juice = MeshInstance3D.new()
	_juice.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_jar.add_child(_juice)
	_juice.position.y = JAR
	_juice.hide()
	var blades := BowlingAssembly.new()
	for i: int in 4:
		blades.box(Vector3(0.05, 0.002, 0.009), Vector3(0, JAR + 0.012 + i * 0.002, 0), GymReception.CHROME, Vector3(0, i * 45.0, 14.0))
	blades.lathe([Vector2(0, 0), Vector2(0.082, 0), Vector2(0.084, 0.014), Vector2(0.03, 0.02), Vector2(0.026, 0.036), Vector2(0, 0.036)], Vector3(0, 0.355, 0), GymClub.INK)
	blades.tube([Vector3(-0.07, 0.33, 0), Vector3(-0.13, 0.32, 0), Vector3(-0.135, 0.2, 0), Vector3(-0.06, 0.17, 0)], 0.009, GymClub.INK)
	part(blades.build(), Vector3.ZERO, _jar)
	var glass := GymReception.add_mesh(_jar, Shapes.lathe(PackedVector2Array([Vector2(0.055, 0.108), Vector2(0.058, 0.112), Vector2(0.081, 0.352), Vector2(0.078, 0.352), Vector2(0.056, JAR)]), BarGlass.clear_glass(), 28))
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hum = loop("loop_gym_reception_blender", BLENDER + Vector3(0, 0.1, 0), -6.0, 24.0)
	_switch = handle("Start the blender", Vector3(0.2, 0.1, 0.22), BLENDER + Vector3(0, 0.05, 0.01), func(_player: Player) -> void: blend())
	handle("Pour from the blender", Vector3(0.24, 0.23, 0.17), BLENDER + Vector3(-0.02, 0.28, 0), pour)


func _build_press() -> void:
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.2, 0.03, 0.26), 0.012, PRESS + Vector3(0, 0.015, 0), GymClub.ORANGE)
	made.cylinder(0.014, 0.46, PRESS + Vector3(0, 0.24, -0.09), GymReception.CHROME)
	made.lathe([Vector2(0.02, 0), Vector2(0.055, 0.02), Vector2(0.06, 0.05), Vector2(0.055, 0.05), Vector2(0.018, 0.012)], PRESS + Vector3(0, 0.19, 0.02), GymReception.CHROME)
	made.box(Vector3(0.03, 0.02, 0.1), PRESS + Vector3(0, 0.215, -0.05), GymReception.CHROME)
	made.box(Vector3(0.05, 0.05, 0.05), PRESS + Vector3(0, 0.44, -0.09), GymClub.ORANGE)
	made.cylinder(0.045, 0.004, PRESS + Vector3(0, 0.032, 0.02), GymReception.CHROME)
	part(made.build(), Vector3.ZERO)
	_lever = pivot(PRESS + Vector3(0, 0.44, -0.09))
	var arm := BowlingAssembly.new()
	arm.tube([Vector3.ZERO, Vector3(0, 0.05, 0.12), Vector3(0, 0.1, 0.27)], 0.008, GymReception.CHROME)
	arm.ball(Vector3.ONE * 0.034, Vector3(0, 0.105, 0.28), GymClub.INK)
	arm.cylinder(0.007, 0.13, Vector3(0, -0.02, 0.11), GymReception.CHROME)
	arm.lathe([Vector2(0, 0), Vector2(0.045, 0.0), Vector2(0.05, 0.01), Vector2(0.02, 0.035), Vector2(0, 0.035)], Vector3(0, -0.11, 0.11), GymReception.CHROME)
	part(arm.build(), Vector3.ZERO, _lever)
	_stream = cylinder(0.0055, 0.15, PRESS + Vector3(0, 0.11, 0.02), "#f0951c r0.1 a0.85")
	_stream.hide()
	handle("Press an orange", Vector3(0.24, 0.56, 0.34), PRESS + Vector3(0, 0.29, 0.03), press_orange)


func _build_glasses() -> void:
	for i: int in 6:
		var glass := BarGlass.make("highball")
		add_child(glass)
		glass.position = Vector3(-1.84 + (i % 3) * 0.085, TOP + 0.004, -0.02 + (i / 3) * 0.085)
	var tray := rounded(Vector3(0.29, 0.006, 0.22), 0.0028, Vector3(-1.755, TOP + 0.002, 0.02), GymClub.SKY)
	tray.name = "Tray"
	handle("Take a glass", Vector3(0.3, 0.2, 0.24), Vector3(-1.755, TOP + 0.09, 0.02), _glass)


# --- Glasses


static func glass_of(held: Held) -> BarGlass:
	return held.get_child(0) as BarGlass if held != null and held.id == &"gym_glass" else null


func _glass(player: Player) -> void:
	sound("clink", Vector3(-1.7, TOP, 0), -14.0)
	if glass_of(Hands.of(player).item) != null:
		Hands.of(player).discard()
		return
	var held := Held.new(&"gym_glass", "Empty glass", Vector3(0.07, 0.15, 0.07))
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.17, -0.24, -0.42))
	held.add_child(BarGlass.make("highball"))
	held.on_use = _drink
	Hands.of(player).take(held)


func _drink(player: Player) -> void:
	var held := Hands.of(player).item
	var glass := glass_of(held)
	if glass == null or glass.total() <= 0.0:
		return
	glass.sip(3.0)
	Sounds.play(player, "slurp" if glass.total() <= 0.0 else "glug", Vector3(0, 1.5, 0), -12.0, 1.15)
	var tip := player.create_tween().set_trans(Tween.TRANS_SINE)
	tip.tween_property(held, "rotation:x", 0.7, 0.2)
	tip.tween_property(held, "rotation:x", 0.0, 0.3).set_delay(0.25)
	if glass.total() <= 0.0:
		held.title = "Empty glass"
		held.verb = ""
	Hands.of(player).describe()


func _fill(player: Player, color: Color, title: String, ounces: float) -> bool:
	var held := Hands.of(player).item
	var glass := glass_of(held)
	if glass == null:
		Captions.say(self, "You need a glass.")
		return false
	if glass.room_left() < 0.5:
		Captions.say(self, "Full.")
		return false
	glass.pour(color, 1.6, minf(ounces, glass.room_left()))
	held.title = title
	held.verb = "Drink"
	Hands.of(player).describe()
	return true


# --- The blender


func add_fruit(id: String) -> void:
	if running:
		return
	if servings > 0:
		Captions.say(self, "There is still juice in the jar.")
		return
	if fruit.size() >= MOST:
		Captions.say(self, "The jar is full.")
		return
	fruit.append(id)
	var from: Vector3 = Vector3(-1.0 + FRUIT.keys().find(id) * 0.27, TOP + 0.1, 0.04)
	var to := BLENDER + Vector3(cos(fruit.size() * 2.4) * 0.024, JAR + 0.03 + (fruit.size() - 1) * 0.028, sin(fruit.size() * 2.4) * 0.024)
	var piece := pivot(from - BLENDER, _whole)
	var many := 7 if id == "blueberry" else 1
	for i: int in many:
		var at := Vector3(cos(i * 2.4), (i % 3) * 0.5, sin(i * 2.4)) * (0.018 if many > 1 else 0.0)
		var shape := part(_fruit(id), at, piece)
		shape.rotation = Vector3(fruit.size() * 1.3 + i, fruit.size() * 2.1, 0.3)
		if id == "banana": # Half of one
			shape.scale = Vector3(1, 1, 0.5)
	var hop := create_tween()
	hop.tween_method(func(along: float) -> void:
		piece.position = (from - BLENDER).lerp(to - BLENDER, along) + Vector3(0, sin(along * PI) * 0.3, 0), 0.0, 1.0, 0.45)
	hop.tween_callback(func() -> void: sound("gym_reception_plop", BLENDER, -8.0, randf_range(0.9, 1.15)))


func _add_ice(player: Player) -> void:
	sound("ice_drop", Vector3(-1.32, TOP, 0), -8.0)
	var glass := glass_of(Hands.of(player).item)
	if glass != null:
		if glass.ice < 3 and glass.room_left() > BarGlass.CUBE_OUNCES:
			glass.add_ice()
		return
	if running or servings > 0 or ice_in_jar >= 3:
		return
	ice_in_jar += 1
	var cube := part(Blocks.rounded_mesh(Vector3.ONE * 0.026, 0.004, "#dff0f6 r0.08"), Vector3(0.02 * cos(ice_in_jar * 2.1), 0.27, 0.02 * sin(ice_in_jar * 2.1)), _whole)
	cube.rotation = Vector3(ice_in_jar, ice_in_jar * 2.0, 0.4)


func blend() -> void:
	if running:
		return
	sound("switch", BLENDER, -6.0)
	running = true
	_hum.pitch_scale = 1.0 if not fruit.is_empty() else 1.25
	_hum.play()
	set_process(true)
	var dry := fruit.is_empty()
	if not dry:
		_mix()
	await get_tree().create_timer(SECONDS if not dry else 1.0, false).timeout
	running = false
	set_process(false)
	_hum.stop()
	_jar.rotation = Vector3.ZERO
	_juice.rotation = Vector3.ZERO
	if dry:
		if servings == 0:
			Captions.say(self, "The jar is empty. Add some fruit first.")
		return
	servings = 1 if fruit.size() < 3 else 2
	Captions.say(self, mix_name + ".")
	fact("gym_blender")
	fruit.clear()
	ice_in_jar = 0
	for old: Node in _whole.get_children():
		old.queue_free()
	_whole.scale = Vector3.ONE
	_whole.position = Vector3.ZERO


## Works out the color and the name of what is in the jar, and starts the whirl.
func _mix() -> void:
	var sum := Vector3.ZERO
	var kinds: Array[String] = []
	for id: String in fruit:
		var color := (FRUIT[id].tint as Color).srgb_to_linear()
		var pull := 1.6 if id == "blueberry" else 1.0
		sum += Vector3(log(color.r + 0.02), log(color.g + 0.02), log(color.b + 0.02)) * pull
		if id not in kinds:
			kinds.append(id)
	var weight := 0.0
	for id: String in fruit:
		weight += 1.6 if id == "blueberry" else 1.0
	sum /= weight
	tint = Color(exp(sum.x) - 0.02, exp(sum.y) - 0.02, exp(sum.z) - 0.02).clamp().linear_to_srgb()
	kinds.sort()
	var named: Dictionary = GymReception.data().mixes
	var plain: String = " and ".join(PackedStringArray(kinds)) if kinds.size() < 3 else ", ".join(PackedStringArray(kinds.slice(0, -1))) + " and " + kinds.back()
	mix_name = named.get(" ".join(PackedStringArray(kinds)), plain.left(1).to_upper() + plain.substr(1))
	_paint.albedo_color = tint
	_level(1 if fruit.size() < 3 else 2, true)
	_juice.show()
	var sink := create_tween().set_parallel()
	sink.tween_property(_whole, "scale", Vector3(1, 0.01, 1), SECONDS * 0.6)
	sink.tween_property(_whole, "position:y", JAR, SECONDS * 0.6)


## A cone of juice in the jar, hollow in the middle while it turns.
func _level(glasses: int, whirling: bool) -> void:
	var high := 0.085 * glasses
	var out := lerpf(0.0555, 0.0785, high / 0.237)
	var outline := PackedVector2Array([Vector2(0, 0), Vector2(0.055, 0.0), Vector2(out, high)])
	outline.append_array(PackedVector2Array([Vector2(out * 0.5, high * 0.78), Vector2(0, high * 0.35)]) if whirling else PackedVector2Array([Vector2(0, high)]))
	_juice.mesh = Shapes.lathe(outline, _paint, 20)


func _process(_delta: float) -> void:
	_jar.rotation = Vector3(randf_range(-0.012, 0.012), 0, randf_range(-0.012, 0.012))
	_juice.rotation = Vector3(randf_range(-0.03, 0.03), randf() * TAU, randf_range(-0.03, 0.03))


func pour(player: Player) -> void:
	if running:
		return
	if servings == 0:
		Captions.say(self, "Nothing blended yet." if not fruit.is_empty() else "Empty.")
		return
	if not _fill(player, tint, mix_name, GLASSFUL):
		return
	servings -= 1
	sound("greenhouse_pour", BLENDER, -10.0, 1.2)
	var tip := create_tween().set_trans(Tween.TRANS_SINE)
	tip.tween_property(_jar, "rotation:x", 0.7, 0.3)
	tip.parallel().tween_property(_jar, "position", BLENDER + Vector3(0, 0.1, 0.1), 0.3)
	tip.tween_property(_jar, "rotation:x", 0.0, 0.3).set_delay(0.5)
	tip.parallel().tween_property(_jar, "position", BLENDER, 0.3).set_delay(0.5)
	if servings == 0:
		_juice.hide()
	else:
		_level(servings, false)


# --- The press


func press_orange(player: Player) -> void:
	if _pressing:
		return
	_pressing = true
	sound("gym_reception_press", PRESS, -4.0)
	var pull := create_tween().set_trans(Tween.TRANS_SINE)
	pull.tween_property(_lever, "rotation:x", 0.42, 0.45)
	pull.tween_property(_lever, "rotation:x", 0.0, 0.4).set_delay(0.3)
	await get_tree().create_timer(0.3, false).timeout
	_stream.show()
	if is_instance_valid(player) and glass_of(Hands.of(player).item) != null:
		_fill(player, FRUIT.orange.tint, "Fresh orange juice", 3.5)
	else:
		Captions.say(self, "The juice runs down the drain. Hold a glass.")
	await get_tree().create_timer(0.7, false).timeout
	_stream.hide()
	_pressing = false
