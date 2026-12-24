class_name RestSalonSiphon
extends Prop
## Coffee made in a vacuum brewer: two glass globes, one above the other, over a spirit
## lamp. Hot water climbs into the upper one, where the coffee is. When the lamp is put
## out, the lower globe cools and draws the coffee down again through its cloth. The
## table is in the data, and the player's side is +Z.

signal served(strength: float)

const TOP := 0.86
const STAND := Vector3(0, TOP, 0)
const LOW := Vector3(0, TOP + 0.185, 0.02) # The middle of the lower globe.
const HIGH := Vector3(0, TOP + 0.385, 0.02)
const GLOBE := 0.066
const LEFT := 0.05 # Water that never climbs.
const HEAT := 11.0 # Seconds to boil.
const COOL := 7.0
const CLIMB := 7.5
const FALL := 5.5
const BREW := 14.0
const MOST := 3 # Spoons.
const STEPS := 26
const ALONE := 45.0
const HINT := "Point and click, or A, D and Space. Hold to pour or stir.   [Q]  Step back"

## One thing on the table to point at.
class Item:
	var id := ""
	var title := ""
	var node: Node3D
	var home := Transform3D.IDENTITY
	var middle := Vector3.ZERO
	var size := Vector2.ZERO

var low := 0.0 ## Water in the lower globe, from 0 to 1.
var high := 0.0 ## And in the upper one.
var spoons := 0
var heat := 0.0
var lit := false
var brewed := 0.0
var stirred := 0.0
var strength := 0.0 ## Of what is in the globes. 0 is water.
var cups := 0

var _station: PropStation
var _items: Array[Item] = []
var _at := 0
var _busy := ""
var _mouse_down := false
var _drawing := false
var _alone := 0.0
var _ready_to_pour := false
var _low_water: MeshInstance3D
var _high_water: MeshInstance3D
var _neck: MeshInstance3D
var _grounds: MeshInstance3D
var _liquid: StandardMaterial3D
var _bubbles: Array[MeshInstance3D] = []
var _flame: MeshInstance3D
var _light: OmniLight3D
var _boil: AudioStreamPlayer3D
var _pour: AudioStreamPlayer3D
var _steam: MeshInstance3D
var _tag: Label3D
var _hint := ""

static var _levels: Dictionary[int, ArrayMesh] = {}


func _ready() -> void:
	remember()
	_build_brewer()
	await FloorManager.breathe(self)
	_build_tools()
	await FloorManager.breathe(self)
	_boil = loop("loop_restaurant_salon_boil", LOW, -12.0, 9.0)
	_pour = loop("loop_penthouse_pour", LOW, -14.0, 9.0)
	_station = station("Make coffee", HINT, Vector3(1.05, 0.55, 0.42), Vector3(0, TOP + 0.27, 0), Vector3(0, TOP + 0.42, 0.78), Vector3(0, TOP + 0.235, 0))
	_station.wants_mouse = true
	_station.field_of_view = 52.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_alone = 0.0
		_point(_at)
		set_process(true))
	_station.finished.connect(func() -> void:
		_let_go()
		_tag.hide())
	set_process(false)
	_show()
	Blocks.light_from_probes(self)


# --- Building


func _build_brewer() -> void:
	const GILT := "#b08a45 r0.34 m0.85"
	var still := pivot(Vector3.ZERO)
	lathe([Vector2(0, 0), Vector2(0.115, 0), Vector2(0.12, 0.006), Vector2(0.112, 0.014), Vector2(0.02, 0.02), Vector2(0, 0.02)], STAND + Vector3(0, 0, -0.01), "rest_wood_loose", still)
	# A stem that rises behind the globes and takes the neck between two leaves.
	tube([Vector3(0, TOP + 0.015, -0.09), Vector3(-0.015, TOP + 0.09, -0.105), Vector3(0.012, TOP + 0.19, -0.11), Vector3(-0.004, TOP + 0.26, -0.085), Vector3(0, TOP + 0.283, -0.04), Vector3(0, TOP + 0.284, 0.0)], 0.0065, GILT, still)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(0, TOP + 0.27, -0.07), Vector3(side * 0.03, TOP + 0.282, -0.03), Vector3(side * 0.031, TOP + 0.284, 0.03), Vector3(side * 0.012, TOP + 0.284, 0.052)], 0.004, GILT, still)
		tube([Vector3(0, TOP + 0.1, -0.105), Vector3(side * 0.05, TOP + 0.15, -0.1), Vector3(side * 0.045, TOP + 0.21, -0.095), Vector3(side * 0.02, TOP + 0.2, -0.1)], 0.0032, GILT, still)
	lathe([Vector2(0.018, -0.016), Vector2(0.024, -0.012), Vector2(0.026, 0.0), Vector2(0.022, 0.014), Vector2(0.015, 0.018)], Vector3(0, TOP + 0.284, 0.02), GILT, still)
	const CLEAR := "#e6f2ee r0.02 a0.17"
	var globe: Array[Vector2] = []
	for i: int in 13: # The lower one is closed but for its neck.
		var angle := -PI / 2.0 + i / 12.0 * PI * 0.91
		globe.append(Vector2(maxf(cos(angle) * GLOBE, 0.0), sin(angle) * GLOBE))
	globe.append(Vector2(0.0145, 0.1))
	lathe(globe, LOW, CLEAR)
	var bowl: Array[Vector2] = [Vector2(0.006, -0.105), Vector2(0.007, -0.075)]
	for i: int in 12: # The upper one is open at the top.
		var angle := -PI / 2.0 + 0.14 + i / 11.0 * PI * 0.72
		bowl.append(Vector2(cos(angle) * GLOBE, sin(angle) * GLOBE))
	bowl.append(Vector2(0.047, 0.062))
	bowl.append(Vector2(0.053, 0.078))
	lathe(bowl, HIGH, CLEAR)
	lathe([Vector2(0.052, 0.077), Vector2(0.0545, 0.0785), Vector2(0.052, 0.08)], HIGH, GILT)
	tube([HIGH + Vector3(0, -0.1, 0), LOW + Vector3(0, -0.052, 0)], 0.0052, CLEAR)
	cylinder(0.017, 0.004, HIGH + Vector3(0, -GLOBE + 0.007, 0), "#e9dfc8 r0.9") # The cloth.
	_liquid = StandardMaterial3D.new()
	_liquid.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_liquid.roughness = 0.04
	_low_water = part(null, LOW)
	_high_water = part(null, HIGH)
	_neck = cylinder(0.0042, 0.1, (LOW + HIGH) / 2.0 + Vector3(0, -0.012, 0), CLEAR)
	for sheet: MeshInstance3D in [_low_water, _high_water, _neck]:
		sheet.material_override = _liquid
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grounds = lathe([Vector2(0, 0), Vector2(0.03, 0.004), Vector2(0.036, 0.012), Vector2(0.02, 0.022), Vector2(0, 0.026)], HIGH + Vector3(0, -GLOBE + 0.008, 0), "#2a160c r0.95")
	for i: int in 12:
		var bubble := ball(0.004 + 0.0012 * (i % 3), LOW, "#f2fbff r0.05 a0.5")
		bubble.hide()
		_bubbles.append(bubble)
	var steam_look := ShaderMaterial.new()
	steam_look.shader = load("res://game/props/hotel/hotel_steam.gdshader") as Shader
	var card := QuadMesh.new()
	card.size = Vector2(0.1, 0.2)
	card.material = steam_look
	_steam = part(card, HIGH + Vector3(0, 0.17, 0))
	_steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_item("globe", "", null, LOW + Vector3(0, 0.0, 0), Vector2(0.14, 0.14))


func _build_tools() -> void:
	var burner := pivot(Vector3(0, TOP + 0.02, 0.02))
	lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.034, 0.012), Vector2(0.026, 0.03), Vector2(0.01, 0.038), Vector2(0.009, 0.048), Vector2(0, 0.048)], Vector3.ZERO, "#5f8f8c r0.08 a0.65", burner)
	lathe([Vector2(0.0, 0.034), Vector2(0.012, 0.034), Vector2(0.012, 0.044), Vector2(0.006, 0.046), Vector2(0.005, 0.052), Vector2(0, 0.052)], Vector3.ZERO, "#b08a45 r0.34 m0.85", burner)
	_flame = MeshInstance3D.new()
	var fire := ShaderMaterial.new()
	fire.shader = load(RestSalonCandelabrum.FLAME) as Shader
	var card := QuadMesh.new()
	card.size = Vector2(0.036, 0.062)
	card.center_offset = Vector3(0, 0.03, 0)
	card.material = fire
	_flame.mesh = card
	_flame.position = Vector3(0, 0.05, 0)
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	burner.add_child(_flame)
	_light = lamp(Vector3(0, 0.09, 0.06), Color("ffb870"), 0.35, 1.6, burner)
	_item("lamp", "Spirit lamp", burner, Vector3(0, 0.035, 0), Vector2(0.1, 0.09))

	var jug := pivot(Vector3(-0.3, TOP, 0.06))
	lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.058, 0.03), Vector2(0.055, 0.075), Vector2(0.034, 0.12), Vector2(0.031, 0.145), Vector2(0.041, 0.17), Vector2(0.038, 0.17), Vector2(0.028, 0.145), Vector2(0, 0.13)], Vector3.ZERO, "#efeadd r0.22", jug)
	lathe([Vector2(0.0592, 0.034), Vector2(0.0596, 0.045), Vector2(0.0585, 0.056)], Vector3.ZERO, "#1f6468 r0.35", jug)
	tube([Vector3(-0.036, 0.155, 0), Vector3(-0.08, 0.15, 0), Vector3(-0.088, 0.1, 0), Vector3(-0.055, 0.055, 0)], 0.006, "#efeadd r0.22", jug)
	_item("jug", "Water", jug, Vector3(0, 0.085, 0), Vector2(0.17, 0.19))

	var tin := pivot(Vector3(-0.45, TOP, -0.06))
	lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.052, 0.006), Vector2(0.05, 0.1), Vector2(0.054, 0.104), Vector2(0.05, 0.108), Vector2(0.046, 0.1), Vector2(0.044, 0.084), Vector2(0, 0.088)], Vector3.ZERO, "#1f5a5e r0.35 m0.2", tin)
	lathe([Vector2(0, 0.0885), Vector2(0.044, 0.0845)], Vector3.ZERO, "#2a160c r0.95", tin)
	for y: float in [0.018, 0.088]:
		lathe([Vector2(0.0512, y), Vector2(0.0525, y + 0.003), Vector2(0.0512, y + 0.006)], Vector3.ZERO, "#b08a45 r0.34 m0.85", tin)
	words("CAFÉ", 0.024, Vector3(0, 0.052, 0.0525), Color("e6cf98"), "deco", tin).visibility_range_end = 5.0
	var scoop := pivot(Vector3(0.018, 0.09, 0.0), tin)
	scoop.rotation.z = -0.7
	tube([Vector3(0, 0, 0), Vector3(0, 0.1, 0)], 0.003, "#c9c8c2 r0.22 m0.95", scoop)
	_item("tin", "Coffee", tin, Vector3(0, 0.07, 0), Vector2(0.12, 0.17))

	var spoon := pivot(Vector3(0.17, TOP + 0.006, 0.1))
	spoon.rotation = Vector3(0, 0.5, PI / 2.0)
	tube([Vector3(0, -0.09, 0), Vector3(0, 0.09, 0)], 0.0036, "#a67a4a r0.6", spoon)
	part(Shapes.sphere(Vector3(0.018, 0.05, 0.007), Blocks.material("#a67a4a r0.6"), 12), Vector3(0, -0.105, 0), spoon)
	_item("spoon", "Bamboo spoon", spoon, Vector3(0, 0.005, 0), Vector2(0.17, 0.05))

	var cup := pivot(Vector3(0.34, TOP, 0.05))
	draw_cup(cup, 0.0, Color.WHITE)
	_item("cup", "Cup", cup, Vector3(0, 0.035, 0), Vector2(0.15, 0.09))

	var slops := pivot(Vector3(0.42, TOP, -0.12))
	lathe([Vector2(0, 0), Vector2(0.035, 0), Vector2(0.062, 0.05), Vector2(0.067, 0.06), Vector2(0.062, 0.058), Vector2(0.034, 0.007), Vector2(0, 0.006)], Vector3.ZERO, "#efeadd r0.22", slops)
	lathe([Vector2(0.0655, 0.0575), Vector2(0.0685, 0.0605), Vector2(0.065, 0.0615)], Vector3.ZERO, "#1f6468 r0.35", slops)
	_item("slops", "Slop bowl", slops, Vector3(0, 0.03, 0), Vector2(0.14, 0.09))

	_tag = words("", 0.018, Vector3.ZERO, Color("ffe9bd"), "serif_italic")
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.no_depth_test = true
	_tag.outline_size = 14
	_tag.outline_modulate = Color(0.05, 0.03, 0.02, 0.85)
	_tag.render_priority = 10
	_tag.outline_render_priority = 9
	_tag.hide()


## A small cup on its saucer, `full` from 0 to 1.
static func draw_cup(root: Node3D, full: float, color: Color) -> void:
	for old: Node in root.get_children():
		old.free()
	var china := Blocks.material("#efeadd r0.22")
	var pieces: Array[Array] = [
		[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.034, 0.004), Vector2(0.066, 0.012), Vector2(0.066, 0.014), Vector2(0.032, 0.007), Vector2(0, 0.006)]), china, 24), Vector3.ZERO],
		[Shapes.lathe(PackedVector2Array([Vector2(0, 0.007), Vector2(0.018, 0.007), Vector2(0.02, 0.012), Vector2(0.034, 0.03), Vector2(0.0385, 0.062), Vector2(0.0365, 0.062), Vector2(0.032, 0.031), Vector2(0.016, 0.014), Vector2(0, 0.013)]), china, 24), Vector3.ZERO],
		[Shapes.tube(PackedVector3Array([Vector3(0.036, 0.052, 0), Vector3(0.056, 0.054, 0), Vector3(0.058, 0.036, 0), Vector3(0.033, 0.026, 0)]), 0.003, china, 8), Vector3.ZERO],
		[Shapes.lathe(PackedVector2Array([Vector2(0.0385, 0.056), Vector2(0.0392, 0.0605), Vector2(0.0375, 0.0628)]), Blocks.material("#1f6468 r0.35"), 24), Vector3.ZERO],
	]
	var node := MeshInstance3D.new()
	node.mesh = Ironwork.join(pieces, "rest_salon_cup")
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(node)
	if full > 0.02:
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(color, 1.0)
		paint.roughness = 0.08
		var top := CylinderMesh.new()
		top.height = 0.001
		top.radial_segments = 20
		top.top_radius = lerpf(0.018, 0.0355, full)
		top.bottom_radius = top.top_radius
		top.material = paint
		var drink := MeshInstance3D.new()
		drink.mesh = top
		drink.position.y = lerpf(0.016, 0.054, full)
		drink.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		root.add_child(drink)


func _item(id: String, title: String, node: Node3D, middle: Vector3, size: Vector2) -> void:
	var item := Item.new()
	item.id = id
	item.title = title
	item.node = node
	if node != null:
		item.home = node.transform
	item.middle = middle + (node.position if node != null else Vector3.ZERO)
	item.size = size
	_items.append(item)


# --- Using it


func _on_pressed(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		if _busy.is_empty():
			_point_with(motion.position)
		return
	var button := event as InputEventMouseButton
	if button != null:
		if button.button_index == MOUSE_BUTTON_LEFT:
			_mouse_down = button.pressed
			if button.pressed and _busy.is_empty():
				_point_with(button.position)
				press(_items[_at].id)
		return
	if event.is_echo():
		return
	if event.is_action_pressed(&"extra"):
		_station.leave()
	elif event.is_action_pressed(&"fire") and _station.is_held():
		press(_items[_at].id)
	elif event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
		_step(1 if event.is_action_pressed(&"right") else -1)


## The next thing to that side, from left to right.
func _step(way: int) -> void:
	var order := range(_items.size())
	order.sort_custom(func(a: int, b: int) -> bool: return _items[a].middle.x + _items[a].middle.y * 0.01 < _items[b].middle.x + _items[b].middle.y * 0.01)
	_point(order[posmod(order.find(_at) + way, order.size())])


func _point_with(at: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	var nearest := 1.25
	for i: int in _items.size():
		var middle := to_global(_items[i].middle)
		var center := camera.unproject_position(middle)
		var across := camera.unproject_position(middle + camera.global_basis.x * _items[i].size.x / 2.0).x - center.x
		var up := center.y - camera.unproject_position(middle + camera.global_basis.y * _items[i].size.y / 2.0).y
		var off := ((at - center) / Vector2(maxf(across, 1.0), maxf(up, 1.0))).abs()
		if maxf(off.x, off.y) < nearest:
			nearest = maxf(off.x, off.y)
			_point(i)


func _point(i: int) -> void:
	_at = i
	_label()


func _label() -> void:
	var item := _items[_at]
	var what := _action_of(item.id)
	_tag.visible = _station.in_use() and _busy.is_empty()
	_tag.text = what if item.title.is_empty() else item.title if what.is_empty() else item.title + "\n" + what
	_tag.position = item.middle + Vector3(0, item.size.y / 2.0 + 0.03, 0.06)


func _action_of(id: String) -> String:
	match id:
		"globe":
			return "Drawing down" if _drawing else "The water is climbing" if high > 0.01 and low > LEFT + 0.01 else "Coffee" if _ready_to_pour else "Water" if low > 0.0 else "The lower globe, empty"
		"lamp":
			return "Put it out" if lit else "Light it"
		"jug":
			return "Hold to fill the lower globe"
		"tin":
			return "Add a spoon (%d of %d)" % [spoons, MOST]
		"spoon":
			return "Hold to stir"
		"cup":
			return "Pour the coffee" if _ready_to_pour else "Not yet"
		"slops":
			return "Empty the globes and start over"
	return ""


## Does what a click on something does. The jug and the spoon go on while it is held.
func press(id: String) -> void:
	match id:
		"lamp":
			_light_lamp(not lit)
		"jug":
			if high > 0.02 or _ready_to_pour:
				_say("The globes are busy. Finish this pot first, or empty it.")
			elif low >= 1.0:
				_say("That is enough for two.")
			else:
				_busy = "jug"
		"tin":
			if _ready_to_pour:
				_say("This pot is made. Pour it.")
			elif spoons >= MOST:
				_say("Three is for poets. Nobody takes four.")
			else:
				_add_spoon()
		"spoon":
			if high < 0.15:
				_say("Wait until the water is up.")
			else:
				_busy = "spoon"
		"cup":
			if _ready_to_pour:
				_serve()
			elif lit and high > 0.5:
				_say("Put the lamp out, and it will come down by itself.")
			else:
				_say("There is no coffee yet.")
		"slops":
			if lit:
				_light_lamp(false)
			_empty()
			sound("greenhouse_pour", Vector3(0.42, TOP, -0.12), -12.0)
	_label()


func _say(text: String) -> void:
	Captions.say(self, text)


func _light_lamp(now: bool) -> void:
	if now and low <= LEFT and high < 0.02:
		_say("The globe would rather have water in it first.")
		return
	if now and _ready_to_pour:
		_say("It is made. Boiling it again would hurt its feelings.")
		return
	lit = now
	sound("hotel_match" if now else "hotel_snuff", LOW, -10.0)
	if not now and high > 0.3:
		_hint = ""
	_show()
	set_process(true)


func _add_spoon() -> void:
	var tin := _items.filter(func(item: Item) -> bool: return item.id == "tin")[0] as Item
	spoons += 1
	sound("greenhouse_soil", HIGH, -18.0, 1.5)
	var tip := create_tween()
	tip.tween_property(tin.node, ^"position", HIGH + Vector3(-0.1, 0.09, 0.0), 0.28).set_trans(Tween.TRANS_SINE)
	tip.tween_property(tin.node, ^"rotation:z", -0.7, 0.15)
	tip.tween_callback(_show)
	tip.tween_property(tin.node, ^"rotation:z", 0.0, 0.15)
	tip.tween_property(tin.node, ^"position", tin.home.origin, 0.28).set_trans(Tween.TRANS_SINE)


func _empty() -> void:
	low = 0.0
	high = 0.0
	spoons = 0
	brewed = 0.0
	stirred = 0.0
	strength = 0.0
	heat = 0.0
	_drawing = false
	_ready_to_pour = false
	_show()


## How good it is, from 0 to 1: two or three spoons, stirred, neither rushed nor forgotten.
func quality() -> float:
	var good := [0.05, 0.45, 1.0, 0.9][spoons] as float
	good *= lerpf(0.55, 1.0, clampf(brewed, 0.0, 1.0)) * lerpf(0.75, 1.0, stirred)
	return good * lerpf(1.0, 0.6, clampf((brewed - 2.2) / 2.0, 0.0, 1.0))


func _verdict() -> String:
	if spoons == 0:
		return "Hot water, beautifully made."
	if brewed > 3.2:
		return "Strong enough to hold an opinion. It was up there a long time."
	if quality() > 0.88:
		return "Clear, dark and round. Nobody has ever made it better."
	if spoons == 1:
		return "Polite coffee. A second spoon would have introduced it."
	if stirred < 0.5:
		return "Good, in places. It wanted stirring."
	if brewed < 0.8:
		return "It came down too soon. It still has things to say."
	return "Good coffee. The palms seem to approve."


func _serve() -> void:
	var player := _station.player
	var color := _color()
	var words_for := _verdict()
	var good := quality()
	cups += 1
	low = maxf(low - 0.5, 0.0)
	if low < 0.2: # Two cups to a pot. Somebody rinses it.
		_empty()
	_show()
	sound("greenhouse_tea_pour", Vector3(0.34, TOP, 0.05), -10.0)
	served.emit(good)
	if player == null:
		return
	_station.leave()
	Hands.of(player).take(cup_held(color, words_for))


## A cup to drink in four sips.
static func cup_held(color: Color, verdict: String) -> Held:
	var held := Held.new(&"coffee_cup", "Cup of coffee", Vector3(0.13, 0.07, 0.13))
	var cup := Node3D.new()
	held.add_child(cup)
	draw_cup(cup, 0.9, color)
	held.verb = "Drink"
	held.data = {"left": 4}
	held.on_use = func(player: Player) -> void:
		var left := int(held.data.left) - 1
		if left < 0:
			Captions.say(held, "Empty. The grounds, if there were any, would say something kind.")
			return
		held.data["left"] = left
		Sounds.play(held, "greenhouse_sip", Vector3.ZERO, -8.0)
		draw_cup(cup, 0.9 * left / 4.0, color)
		Blocks.light_from_probes(cup)
		if left == 3:
			Captions.say(held, verdict)
		elif left == 0:
			held.title = "Empty cup"
			held.verb = ""
			Hands.of(player).describe()
	return held


func _color() -> Color:
	var water := Color(0.78, 0.9, 0.88, 0.32)
	var amber := Color(0.42, 0.17, 0.04, 0.8)
	var dark := Color(0.09, 0.035, 0.015, 0.95)
	return water.lerp(amber, clampf(strength * 2.0, 0.0, 1.0)).lerp(dark, clampf(strength * 2.0 - 1.0, 0.0, 1.0))


func _let_go() -> void:
	if not _busy.is_empty():
		for item: Item in _items:
			if item.id == _busy:
				item.node.transform = item.home
	_busy = ""
	_pour.stop()


func _process(delta: float) -> void:
	var using := _station.in_use()
	if not _busy.is_empty():
		if _mouse_down or _station.is_held():
			_work(delta)
		else:
			_let_go()
			_label()
	_heat_up(delta)
	if using:
		_guide()
	else:
		_alone += delta
		if lit and _alone > ALONE: # Never left burning.
			_light_lamp(false)
	if not using and not lit and heat <= 0.0 and not _drawing:
		_boil.stop()
		set_process(false)


func _work(delta: float) -> void:
	var node: Node3D
	for item: Item in _items:
		if item.id == _busy:
			node = item.node
	if _busy == "jug":
		low = minf(low + delta * 0.3, 1.0)
		node.position = node.position.lerp(LOW + Vector3(-0.15, 0.07, 0.06), 1.0 - exp(-12.0 * delta))
		node.rotation.z = lerpf(node.rotation.z, -1.0, 1.0 - exp(-9.0 * delta))
		if not _pour.playing:
			_pour.play(randf())
		_pour.pitch_scale = 0.9 + low * 0.7
		_show()
		if low >= 1.0:
			_let_go()
	else:
		stirred = minf(stirred + delta * 0.45, 1.0)
		var turn := Time.get_ticks_msec() * 0.008
		node.position = HIGH + Vector3(cos(turn) * 0.024, 0.078, sin(turn) * 0.024)
		node.rotation = Vector3(sin(turn) * 0.2, 0, -cos(turn) * 0.2)
		if Engine.get_process_frames() % 40 == 0:
			sound("greenhouse_tea_clink", HIGH, -24.0, 1.4)


## The physics of it: a full globe boils, its steam lifts the water, and it all comes back
## as the globe cools.
func _heat_up(delta: float) -> void:
	heat = minf(heat + delta / HEAT, 1.0) if lit else maxf(heat - delta / COOL, 0.0)
	var changed := false
	if lit and heat >= 1.0 and low > LEFT:
		var step := minf(delta / CLIMB, low - LEFT)
		low -= step
		high += step
		changed = true
	if high > 0.05 and spoons > 0:
		var pace := delta / BREW * lerpf(0.6, 1.6, stirred)
		brewed += pace
		strength = clampf(brewed, 0.0, 1.0) * [0.0, 0.42, 0.8, 1.0][spoons]
		changed = true
	if not lit and heat < 0.55 and high > 0.0:
		if not _drawing:
			_drawing = true
			sound("restaurant_salon_draw", LOW, -5.0)
		var step := minf(delta / FALL, high)
		high -= step
		low += step
		changed = true
		if high <= 0.0:
			_drawing = false
			_ready_to_pour = true
			_label()
	var boiling := smoothstep(0.55, 1.0, heat) if lit or heat > 0.55 else 0.0
	if boiling > 0.02 and (low > 0.0 or high > 0.0):
		_boil.volume_db = linear_to_db(boiling) - 9.0
		if not _boil.playing:
			_boil.play()
	elif _boil.playing:
		_boil.stop()
	_blow_bubbles(boiling)
	_steam.visible = high > 0.1 and heat > 0.4
	if changed:
		_show()


## In the lower globe while it boils, then in the upper one, which the steam stirs.
func _blow_bubbles(boiling: float) -> void:
	var clock := Time.get_ticks_msec() * 0.001
	for i: int in _bubbles.size():
		var up := i % 2 == 1 and high > 0.2
		var depth := high if up else low
		var bubble := _bubbles[i]
		bubble.visible = boiling > 0.05 + (i % 6) * 0.12 and depth > 0.04
		if not bubble.visible:
			continue
		var life := fposmod(clock * (0.9 + 0.13 * i) + i * 0.37, 1.0)
		var top := _surface(depth)
		var y := lerpf(-GLOBE * 0.82, top - 0.003, life)
		var wide := sqrt(maxf(GLOBE * GLOBE - y * y, 0.0)) * 0.7
		var turn := i * 2.4 + clock * 0.7
		bubble.position = (HIGH if up else LOW) + Vector3(cos(turn) * wide * fposmod(i * 0.37, 1.0), y, sin(turn) * wide * fposmod(i * 0.37, 1.0))
		bubble.scale = Vector3.ONE * lerpf(0.4, 1.1, life)


## What to do next, along the bottom of the screen.
func _guide() -> void:
	var now := HINT
	if _ready_to_pour:
		now = "It is ready. Pour it into the cup.   [Q]  Step back"
	elif _drawing:
		now = "Watch.   [Q]  Step back"
	elif low + high < 0.3:
		now = "Hold the jug to fill the lower globe.   [Q]  Step back"
	elif spoons == 0:
		now = "Add coffee. Two spoons is usual.   [Q]  Step back"
	elif not lit and high < 0.05:
		now = "Light the lamp.   [Q]  Step back"
	elif lit and low > LEFT + 0.02:
		now = "Wait for the water to climb.   [Q]  Step back"
	elif lit and stirred < 0.9:
		now = "Stir it.   [Q]  Step back"
	elif lit:
		now = "Give it a moment, then put the lamp out.   [Q]  Step back"
	if now != _hint:
		_hint = now
		_station.say_hint(now)


func _show() -> void:
	_liquid.albedo_color = _color()
	_low_water.mesh = _level(low)
	_high_water.mesh = _level(high)
	_neck.visible = lit and heat >= 1.0 and low > LEFT + 0.005 or _drawing
	_grounds.visible = spoons > 0 and high < 0.12
	_grounds.scale = Vector3.ONE * (0.6 + 0.2 * spoons)
	_flame.visible = lit
	_light.visible = lit
	_steam.visible = high > 0.1 and heat > 0.4


## How high the surface is from a globe's middle, at a fill from 0 to 1.
static func _surface(full: float) -> float:
	return lerpf(-GLOBE + 0.004, GLOBE * 0.62, pow(clampf(full, 0.0, 1.0), 0.8))


## The water in a globe. A few shapes serve every level.
static func _level(full: float) -> ArrayMesh:
	var step := roundi(clampf(full, 0.0, 1.0) * STEPS)
	if step == 0:
		return null
	if not _levels.has(step):
		var top := _surface(float(step) / STEPS)
		var inside := GLOBE - 0.0025
		var outline := PackedVector2Array()
		for i: int in 10:
			var y := lerpf(-inside, top, i / 9.0)
			outline.append(Vector2(sqrt(maxf(inside * inside - y * y, 0.0)), y))
		outline.append(Vector2(0, top))
		_levels[step] = Shapes.lathe(outline, null, 24)
	return _levels[step]


func capture() -> Variant:
	return {"low": low, "high": high, "spoons": spoons, "brewed": brewed, "stirred": stirred, "strength": strength, "ready": _ready_to_pour, "cups": cups}


func restore(state: Variant) -> void:
	var kept: Dictionary = state
	spoons = clampi(int(kept.get("spoons", 0)), 0, MOST)
	brewed = float(kept.get("brewed", 0.0))
	stirred = float(kept.get("stirred", 0.0))
	strength = float(kept.get("strength", 0.0))
	cups = int(kept.get("cups", 0))
	# While nobody was here the lamp went out, and whatever was up came down.
	high = 0.0
	low = clampf(float(kept.get("low", 0.0)) + float(kept.get("high", 0.0)), 0.0, 1.0)
	_ready_to_pour = bool(kept.get("ready", false)) or float(kept.get("high", 0.0)) > 0.05
	lit = false
	heat = 0.0
	_drawing = false
	_show()
