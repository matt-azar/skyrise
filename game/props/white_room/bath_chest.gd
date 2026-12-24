extends WhiteRoomBathFitting
## A chest of three drawers: spectacles to try, neckties that were only ever seen
## tied, and gloves. A shoe horn lies on top.

const LENSES := "res://game/props/white_room/bath_lenses.gdshader"
const SIZE := Vector3(1.1, 0.24, 0.24)
const WEAR := 6.0 # Seconds.
const PAIRS: Array[String] = [
	"For someone who needed them very much.",
	"For someone with twice as many eyes.",
	"For someone whose eyes look sideways.",
	"For someone a great deal larger.",
	"Only the idea of spectacles. There is no glass in these.",
]

var wearing := -1

var _next := 0
var _pairs: Array[Node3D] = []
var _horn: Node3D
var _horn_place: Interactable


func _ready() -> void:
	remember()
	middle = Vector3(0, 0.5, 0.1)
	var titles: Array[String] = ["the top drawer", "the middle drawer", "the bottom drawer"]
	for i: int in 3:
		var drawer := pivot(Vector3(0, 0.79 - i * 0.27, 0.15))
		rounded(Vector3(SIZE.x, SIZE.y, 0.022), 0.006, Vector3.ZERO, WHITE, drawer)
		for side: float in [-1.0, 1.0]:
			box(Vector3(SIZE.x - 0.08, 0.005, 0.004), Vector3(0, side * 0.09, 0.0115), GOLD, drawer)
			box(Vector3(0.005, 0.18, 0.004), Vector3(side * (SIZE.x / 2.0 - 0.04), 0, 0.0115), GOLD, drawer)
			ball(0.016, Vector3(side * 0.28, 0, 0.026), GOLD, drawer)
			box(Vector3(0.012, 0.14, SIZE.z), Vector3(side * (SIZE.x / 2.0 - 0.015), -0.04, -SIZE.z / 2.0), WHITE, drawer)
		box(Vector3(SIZE.x - 0.03, 0.01, SIZE.z), Vector3(0, -0.005, -SIZE.z / 2.0), "#8f9f92 r0.95", drawer)
		box(Vector3(SIZE.x - 0.03, 0.14, 0.01), Vector3(0, -0.04, -SIZE.z + 0.005), WHITE, drawer)
		merge_parts(drawer)
		var inside := pivot(Vector3(0, 0.002, -SIZE.z / 2.0), drawer)
		match i:
			0: _fill_spectacles(inside)
			1: _fill_neckties(inside)
			2: _fill_gloves(inside)
		var one := opens(drawer, ^"position:z", 0.15 + SIZE.z * 0.95, titles[i], Vector3(SIZE.x, 0.18, 0.06), Vector3(0, -0.03, 0.02))
		one.sounds = [S + "drawer", S + "drawer"]
	_horn = pivot(Vector3(0.3, 0.965, 0.02))
	_make_horn(_horn)
	_horn_place = handle("Take the shoe horn", Vector3(0.34, 0.09, 0.12), Vector3(0.3, 0.99, 0.02), _use_horn)
	live()


func _fill_spectacles(inside: Node3D) -> void:
	for i: int in PAIRS.size():
		var pair := pivot(Vector3((i - 2) * 0.2, 0.012, 0), inside)
		var eyes: Array[float] = _eyes(i)
		var wide: float = [0.026, 0.016, 0.024, 0.042, 0.026][i]
		for x: float in eyes:
			var ring: Array[Vector3] = []
			for step: int in 17:
				ring.append(Vector3(x + cos(TAU * step / 16.0) * wide, 0, sin(TAU * step / 16.0) * wide))
			tube(ring, 0.0022, GOLD, pair)
			if i != 4:
				part(Shapes.lathe(PackedVector2Array([Vector2(wide, 0), Vector2(0, 0.002)]), Blocks.material("#c8dce4 r0.05 a0.35"), 16), Vector3(x, 0, 0), pair)
		for n: int in eyes.size() - 1:
			tube([Vector3(eyes[n] + wide, 0, 0), Vector3((eyes[n] + eyes[n + 1]) / 2.0, 0.004, -0.006), Vector3(eyes[n + 1] - wide, 0, 0)], 0.0022, GOLD, pair)
		for side: float in [-1.0, 1.0]:
			var edge := side * (absf(eyes[0]) + wide)
			tube([Vector3(edge, 0, 0), Vector3(edge, 0.004, 0.02), Vector3(side * -0.01, 0.008, 0.055 + wide * 0.5)], 0.0018, GOLD, pair)
		merge_parts(pair)
		_pairs.append(pair)
	handle("Try on a pair of spectacles", Vector3(SIZE.x - 0.08, 0.08, 0.2), Vector3(0, 0.05, 0), _try_on, inside)


func _eyes(pair: int) -> Array[float]:
	match pair:
		1: return [-0.054, -0.018, 0.018, 0.054]
		2: return [-0.07, 0.07]
		3: return [-0.045, 0.045]
	return [-0.032, 0.032]


func _fill_neckties(inside: Node3D) -> void:
	for i: int in 6:
		var paint: String = ["#4a5a62 r0.6", "#6f8f78 r0.6", "#8a5a50 r0.6", "#3a3f48 r0.6", "#a89a70 r0.6", "#5a6a7a r0.6"][i]
		var x := (i - 2.5) * 0.165
		part(Shapes.prism(PackedVector2Array([Vector2(-0.018, 0.0), Vector2(-0.034, -0.12), Vector2(0, -0.155), Vector2(0.034, -0.12), Vector2(0.018, 0.0)]), 0.008, Blocks.material(paint)), Vector3(x, 0.01, -0.04), inside).rotation.x = -PI / 2.0
		rounded(Vector3(0.044, 0.026, 0.036), 0.009, Vector3(x, 0.016, -0.05), paint, inside)
		tube([Vector3(x - 0.012, 0.012, -0.06), Vector3(x - 0.045, 0.012, -0.085), Vector3(x, 0.012, -0.105), Vector3(x + 0.045, 0.012, -0.085), Vector3(x + 0.012, 0.012, -0.06)], 0.007, paint, inside)
	merge_parts(inside)
	handle("Untie a necktie", Vector3(SIZE.x - 0.08, 0.08, 0.2), Vector3(0, 0.05, 0), func(_player: Player) -> void:
		sound(S + "robe", Vector3(0, 0.5, 0.2), -10.0, 1.3)
		Captions.say(self, "The knot is part of the cloth. Nobody told them it comes undone."), inside)


func _fill_gloves(inside: Node3D) -> void:
	for i: int in 3:
		for side: float in [-1.0, 1.0]:
			var glove := pivot(Vector3((i - 1) * 0.32 + side * 0.07, 0.014, 0.02), inside)
			glove.rotation.y = side * 0.12
			rounded(Vector3(0.075, 0.016, 0.09), 0.008, Vector3.ZERO, LINEN, glove)
			for finger: int in 5: # And a thumb.
				var x := (finger - 2) * 0.0155
				tube([Vector3(x, 0, -0.04), Vector3(x * 1.25, 0, -0.095 + absf(x) * 0.5)], 0.0072, LINEN, glove)
			tube([Vector3(side * -0.03, 0, 0.01), Vector3(side * -0.058, 0, -0.025)], 0.008, LINEN, glove)
	merge_parts(inside)
	handle("Try on a glove", Vector3(SIZE.x - 0.08, 0.08, 0.2), Vector3(0, 0.05, 0), func(_player: Player) -> void:
		sound(S + "robe", Vector3(0, 0.3, 0.2), -10.0, 1.3)
		Captions.say(self, "There is a finger left over."), inside)


func _try_on(_player: Player) -> void:
	if wearing >= 0:
		return
	wearing = _next
	_next = (_next + 1) % PAIRS.size()
	_pairs[wearing].hide()
	sound("click", Vector3(0, 0.8, 0.3), -14.0, 1.5)
	Captions.say(self, PAIRS[wearing], 4.0)
	var glass := ColorRect.new()
	glass.set_anchors_preset(Control.PRESET_FULL_RECT)
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := ShaderMaterial.new()
	look.shader = load(LENSES) as Shader
	look.set_shader_parameter(&"pair", wearing)
	look.set_shader_parameter(&"amount", 0.0)
	glass.material = look
	var layer := CanvasLayer.new()
	layer.layer = 0 # Under the captions.
	layer.add_child(glass)
	add_child(layer)
	var tween := create_tween()
	tween.tween_property(look, "shader_parameter/amount", 1.0, 0.5)
	tween.tween_interval(WEAR)
	tween.tween_property(look, "shader_parameter/amount", 0.0, 0.5)
	await tween.finished
	layer.queue_free()
	_pairs[wearing].show()
	wearing = -1


static func _make_horn(parent: Node3D) -> void:
	var horn := Blocks.add_mesh(parent, "Horn", Shapes.sphere(Vector3(0.24, 0.016, 0.045), Blocks.material("#d8d2c0 r0.3"), 16), Vector3(0, 0.01, 0))
	horn.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	var ring := Blocks.add_mesh(parent, "Ring", Shapes.sphere(Vector3(0.03, 0.02, 0.03), Blocks.material(GOLD), 12), Vector3(0.12, 0.01, 0))
	ring.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC


func _use_horn(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item != null and hands.item.id == &"white_room_shoe_horn":
		hands.discard()
		_horn.show()
		_horn_place.prompt = "Take the shoe horn"
		return
	if not _horn.visible:
		Captions.say(self, "A clean place where a shoe horn goes.")
		return
	_horn.hide()
	_horn_place.prompt = "Put back the shoe horn"
	var held := Held.new(&"white_room_shoe_horn", "Shoe horn", Vector3(0.26, 0.03, 0.05))
	_make_horn(held)
	held.verb = "Blow"
	held.pose = Transform3D(Basis(Vector3.UP, 0.9) * Basis(Vector3.BACK, 0.4), Vector3(0.17, -0.18, -0.42))
	held.on_use = func(by: Player) -> void:
		Sounds.play(by.camera, "aquarium_shell", Vector3(0, -0.1, -0.3), -12.0, 1.6)
		Captions.say(by, "A small, polite note. That may be what they thought it was for.")
	hands.take(held)
