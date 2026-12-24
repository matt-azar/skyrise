class_name LibRarePalimpsest
extends LibRareBench
## Four leaves that were scraped and written on again, and a lamp whose light can
## be changed. Each kind of light brings up a different piece of the first
## writing: ink that is left in the skin, ink that is only stained, and lines
## that were scored with no ink at all. The words are in rare_palimpsest.json.

const LIGHTS: Array[String] = ["daylight", "raking", "ultraviolet", "infrared"]
const SAID: Array[String] = ["Daylight. A prayer, in a careful hand.", "The lamp lies down. Every scratch throws a shadow.", "Ultraviolet. The skin glows, and old ink doesn't.", "Infrared. The new ink goes away, and leaves what was there."]
const PAGE := Vector2(0.27, 0.371)
const PLACE := Vector3(0, 0.83, 0.02)
## The part of the page, from 0 to 1, that each piece of writing is in.
const PARTS: Dictionary[int, Rect2] = {1: Rect2(0.12, 0.765, 0.76, 0.12), 2: Rect2(0.12, 0.125, 0.76, 0.29), 3: Rect2(0.12, 0.46, 0.76, 0.24)}
const CELLS := Vector2i(4, 2)
const TINTS: Array[Color] = [Color("fff0d8"), Color("ffb060"), Color("4a63ff"), Color("8a2020")]

var leaf := 0
var light := 0
## Read pieces, as leaf * 4 + light.
var read: Dictionary[int, bool] = {}

var _words: Array = []
var _look: ShaderMaterial
var _wheel: Node3D
var _head: Node3D
var _lit: Dictionary[Vector3i, bool] = {} # Leaf and light, then the cell, that the lamp has been over.
var _power := 0.0


func _ready() -> void:
	remember()
	_words = (JSON.parse_string(FileAccess.get_file_as_string("res://data/grand_library/rare_palimpsest.json")) as Dictionary).leaves
	surface = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(16)), PLACE)
	reach = PAGE * 0.56
	set_up("Look under the prayer", "[Mouse]  Move the lamp     [A] [D]  Change its light     [W] [S]  Turn the leaf", Vector3(0.95, 0.3, 0.6), Vector3(0, 0.9, 0), over(Vector2(0, 0.01), 0.56), over(Vector2.ZERO), 44.0)
	_look = ShaderMaterial.new()
	_look.shader = load("res://game/props/lib/rare_palimpsest.gdshader") as Shader
	_look.set_shader_parameter(&"parchment", load("res://art/textures/moby_library/paper.jpg"))
	_look.set_shader_parameter(&"aspect", PAGE.y / PAGE.x)
	var plane := PlaneMesh.new()
	plane.size = PAGE
	plane.material = _look
	var sheet := part(plane, Vector3.ZERO)
	sheet.transform = surface
	sheet.visibility_range_end = 0.0
	# A lamp with a wheel of four glasses in front of it
	_head = pivot(over(Vector2(0.12, -0.15), 0.16))
	part(Ironwork.join([
		[Ironwork.spun([Vector2(0.02, 0), Vector2(0.03, 0.002), Vector2(0.026, 0.05), Vector2(0.014, 0.068), Vector2(0, 0.07)], "#5c7f73 r0.5 m0.4"), Vector3.ZERO],
		[Ironwork.rod(Vector3(0, 0.06, 0), Vector3(0, 0.1, -0.02), 0.004, "lib_brass_loose"), Vector3.ZERO]]), Vector3.ZERO, _head)
	_wheel = pivot(Vector3(0.033, -0.004, 0), _head)
	var glasses: Array[Array] = [[Shapes.lathe(PackedVector2Array([Vector2(0.046, -0.002), Vector2(0.049, 0.0), Vector2(0.046, 0.002)]), Blocks.material("lib_brass_loose")), Vector3.ZERO]]
	for i: int in 4:
		var way := Vector3.LEFT.rotated(Vector3.UP, i * PI / 2.0)
		glasses.append([Ironwork.spun([Vector2(0, -0.0015), Vector2(0.018, -0.0015), Vector2(0.018, 0.0015), Vector2(0, 0.0015)], "#%s r0.1 g0.5" % TINTS[i].to_html(false), 16), way * 0.026])
	part(Ironwork.join(glasses), Vector3.ZERO, _wheel)
	work_light(Vector3(0, 1.0, 0.1), 0.3, 0.9)
	_show()


func capture() -> Dictionary:
	return {"leaf": leaf, "light": light, "read": read.keys()}


func restore(state: Dictionary) -> void:
	leaf = clampi(int(state.get("leaf", 0)), 0, _words.size() - 1)
	light = clampi(int(state.get("light", 0)), 0, 3)
	read.clear()
	for one: Variant in state.get("read", []):
		read[int(one)] = true
	_show()


func _show() -> void:
	_look.set_shader_parameter(&"inks", load("res://art/grand_library/rare/palimpsest_%d.png" % (leaf + 1)))
	_look.set_shader_parameter(&"dry", load("res://art/grand_library/rare/palimpsest_dry_%d.png" % (leaf + 1)))
	_look.set_shader_parameter(&"light", light)
	_wheel.rotation.y = -light * PI / 2.0
	_lamp.light_color = TINTS[light]


func change_light(step: int) -> void:
	light = posmod(light + step, 4)
	_lit.clear()
	sound("lib_rare_click", _head.position, -8.0)
	_show()
	Captions.say(self, SAID[light], 3.0)


func turn_leaf(step: int) -> void:
	leaf = posmod(leaf + step, _words.size())
	_lit.clear()
	sound("lib_rare_parchment", PLACE, -7.0)
	_show()
	var found := 0
	for kind: int in [1, 2, 3]:
		found += int(read.has(leaf * 4 + kind))
	Captions.say(self, "Leaf %d of %d.%s" % [leaf + 1, _words.size(), "" if found == 0 else " You have read all of it." if found == 3 else " There is more under this one."], 3.0)


func _started() -> void:
	Captions.say(self, SAID[light], 3.5)


func _stopped() -> void:
	_look.set_shader_parameter(&"power", 0.0)
	_power = 0.0
	_head.position = over(Vector2(0.12, -0.15), 0.16)
	_head.basis = Basis.IDENTITY


func _key(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		change_light(1)
	elif event.is_action_pressed(&"left"):
		change_light(-1)
	elif event.is_action_pressed(&"back"):
		turn_leaf(1)
	elif event.is_action_pressed(&"forward"):
		turn_leaf(-1)


func _work(delta: float, _held: bool) -> void:
	_power = move_toward(_power, 1.0, delta * 3.0)
	var at := hand / PAGE + Vector2.ONE * 0.5
	_look.set_shader_parameter(&"power", _power)
	_look.set_shader_parameter(&"lamp", at)
	# To one side of what it lights, so that it is never in the way.
	var goal := over(hand + Vector2(0.105, -0.075), 0.03 if light == 1 else 0.13)
	_head.position = _head.position.lerp(goal, 1.0 - exp(-14.0 * delta))
	_head.basis = surface.basis * Basis.from_euler(Vector3(deg_to_rad(-18), 0, deg_to_rad(-70 if light == 1 else -28)))
	_lamp.position = over(hand, 0.2)
	shine(at)


## The lamp has been over a place on the page, from 0 to 1.
func shine(at: Vector2) -> void:
	var piece := leaf * 4 + light
	if not PARTS.has(light) or read.has(piece):
		return
	var part_: Rect2 = PARTS[light]
	var missing := false
	for x: int in CELLS.x:
		for y: int in CELLS.y:
			var cell := Vector3i(piece, x, y)
			var middle := part_.position + part_.size * Vector2((x + 0.5) / CELLS.x, (y + 0.5) / CELLS.y)
			if ((at - middle) * Vector2(1.0, PAGE.y / PAGE.x)).length() < 0.2:
				_lit[cell] = true
			missing = missing or not _lit.has(cell)
	if missing:
		return
	read[piece] = true
	var words_: String = _words[leaf][LIGHTS[light]]
	Captions.say(self, "“%s”" % words_, 3.0 + words_.length() * 0.06)
	if read.size() >= _words.size() * 3:
		Lanthorn.stamp(self, "scraped")
