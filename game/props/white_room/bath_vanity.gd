extends WhiteRoomBathFitting
## The double basin: four taps that all run the same, soap that never wears down,
## a toothbrush for somebody else's teeth, and the things for shaving.

const TOP := 0.9 # The counter.
const APART := 0.66
const WATER_AT := TOP + 0.035
const HAIR: Array[String] = ["#241a14 r0.6", "#6b655e r0.6", "#b4b2ae r0.6", "#fbfbf8 r0.5"]
const HAIR_LINES: Array[String] = [
	"Three hairs, dark. The basin was clean a moment ago.",
	"Three hairs, gray.",
	"Three hairs, nearly white.",
	"White hairs. There are not many left to lose.",
]

var washes := 0 # With the soap.

var _on: Array[bool] = [false, false, false, false] # Red and blue, left then right.
var _streams: Array[MeshInstance3D] = []
var _hiss: Array[AudioStreamPlayer3D] = []
var _taps: Array[Interactable] = []
var _hairs: Array[Node3D] = []
var _soap: Node3D
var _brush: Node3D
var _tried_tap := -1
var _said_same := false
var _brushed := false
var _busy := false


func _ready() -> void:
	remember()
	middle = Vector3(0, 1.0, 0.3)
	for sink: int in 2:
		var x := (sink * 2 - 1) * APART
		var stream := cylinder(0.009, 0.17, Vector3(x, WATER_AT + 0.085, 0.24), WATER)
		stream.hide()
		_streams.append(stream)
		_hiss.append(loop("loop_water_tap", Vector3(x, TOP + 0.1, 0.3), -14.0, 9.0))
		for side: int in 2:
			_make_tap(sink * 2 + side, Vector3(x + (side * 2 - 1) * 0.16, TOP + 0.06, 0.1))
		_make_hairs(sink)
		handle("Wash your face", Vector3(0.44, 0.16, 0.3), Vector3(x, TOP + 0.06, 0.33), _wash.bind(sink))
	_make_soap()
	_make_toothbrush()
	_make_razor()
	live()
	_show()


func more() -> Variant:
	return washes


func restore_more(state: Variant) -> void:
	washes = int(state)


func _make_tap(number: int, at: Vector3) -> void:
	var cross := pivot(at)
	for turn: int in 2:
		rounded(Vector3(0.068, 0.011, 0.011), 0.005, Vector3.ZERO, GOLD, cross).rotation.y = turn * PI / 2.0
	lathe([Vector2(0, 0.012), Vector2(0.012, 0.01), Vector2(0.014, 0.0)], Vector3(0, 0.002, 0), GOLD, cross)
	merge_parts(cross)
	cylinder(0.008, 0.003, at + Vector3(0, 0.0135, 0), "#a8453a r0.3" if number % 2 == 0 else "#3a62a0 r0.3")
	_taps.append(handle("", Vector3(0.1, 0.1, 0.1), at, func(_player: Player) -> void:
		_on[number] = not _on[number]
		sound("hotel_tap_squeak", at, -14.0, 1.4)
		create_tween().tween_property(cross, "rotation:y", cross.rotation.y + (1.3 if _on[number] else -1.3), 0.25)
		_feel(number)
		_show()))


## Fills a cup, if one is being held, and notices the temperature.
func _feel(number: int) -> void:
	if not _on[number]:
		return
	var held := Hands.carried(self)
	if held != null and held.data.has("water"):
		held.data["water"] = 1.0
		held.data["filled"] = true
		Captions.say(self, "Filled to the top.")
	elif _tried_tap >= 0 and _tried_tap % 2 != number % 2 and not _said_same:
		_said_same = true
		Captions.say(self, "Red and blue. Both are exactly as warm as each other.")
	_tried_tap = number


func _show() -> void:
	for sink: int in 2:
		var flow := int(_on[sink * 2]) + int(_on[sink * 2 + 1])
		_streams[sink].visible = flow > 0
		_streams[sink].scale = Vector3(0.7 + 0.35 * flow, 1, 0.7 + 0.35 * flow)
		if flow > 0 and not _hiss[sink].playing:
			_hiss[sink].play()
		elif flow == 0:
			_hiss[sink].stop()
	for i: int in 4:
		_taps[i].prompt = ("Turn off the %s tap" if _on[i] else "Turn on the %s tap") % ["red", "blue"][i % 2]


func _make_hairs(sink: int) -> void:
	var hairs := pivot(Vector3((sink * 2 - 1) * APART, TOP + 0.034, 0.34))
	var random := RandomNumberGenerator.new()
	random.seed = 11 + sink
	for i: int in 3 + sink * 2:
		var at := Vector3(random.randf_range(-0.07, 0.07), 0.002, random.randf_range(-0.03, 0.06))
		var way := random.randf() * TAU
		var path: Array[Vector3] = []
		for step: int in 6:
			path.append(at + Vector3(cos(way), 0, sin(way)) * step * 0.007)
			way += 0.35
		part(Shapes.tube(PackedVector3Array(path), 0.0008, Blocks.material(HAIR[0]), 4), Vector3.ZERO, hairs)
	merge_parts(hairs)
	_hairs.append(hairs)
	handle("Look closer", Vector3(0.18, 0.02, 0.12), Vector3(0, 0.055, 0.0) + hairs.position + Vector3(0, 0, 0.115), func(_player: Player) -> void:
		Captions.say(self, by_age(HAIR_LINES)))


func _grow_old(age: int, _instant: bool) -> void:
	for hairs: Node3D in _hairs:
		(hairs.get_child(0) as MeshInstance3D).material_override = Blocks.material(HAIR[age])


func _wash(_player: Player, sink: int) -> void:
	if _busy:
		return
	_busy = true
	var ran := _on[sink * 2]
	_on[sink * 2] = true
	_show()
	sound(S + "splash", Vector3((sink * 2 - 1) * APART, TOP + 0.1, 0.3), -4.0)
	# Eyes shut. The light comes through.
	var lids := ColorRect.new()
	lids.color = Color(0.72, 0.78, 0.8, 0.0)
	lids.set_anchors_preset(Control.PRESET_FULL_RECT)
	lids.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var layer := CanvasLayer.new()
	layer.layer = 0 # Under the captions.
	layer.add_child(lids)
	add_child(layer)
	var blink := create_tween()
	blink.tween_property(lids, "color:a", 1.0, 0.25)
	blink.tween_interval(1.0)
	blink.tween_property(lids, "color:a", 0.0, 0.7)
	await blink.finished
	layer.queue_free()
	_on[sink * 2] = ran
	_show()
	Captions.say(self, by_age([
		"The water is as warm as your hands.",
		"The water is a little warmer than it was. Somebody noticed.",
		"The water takes its time.",
		"The water has been running for years.",
	]))
	if room != null:
		room.tell(&"washed")
	_busy = false


func _make_soap() -> void:
	lathe([Vector2(0.0, 0.004), Vector2(0.03, 0.0), Vector2(0.068, 0.014), Vector2(0.071, 0.018), Vector2(0.06, 0.016), Vector2(0.0, 0.01)], Vector3(0, TOP, 0.32), CHINA)
	_soap = pivot(Vector3(0, TOP + 0.012, 0.32))
	rounded(Vector3(0.085, 0.032, 0.056), 0.014, Vector3(0, 0.016, 0), "#cfd9c4 r0.35", _soap)
	nearly("SOAP", 0.014, Vector3(0, 0.0325, 0), Color("93a488"), _soap)
	(_soap.get_child(1) as Node3D).rotation.x = -PI / 2.0
	handle("Use the soap", Vector3(0.15, 0.09, 0.13), Vector3(0, TOP + 0.03, 0.32), func(_player: Player) -> void:
		washes += 1
		sound(S + "lather", _soap.position, -12.0, 1.2)
		var turn := create_tween().set_trans(Tween.TRANS_SINE)
		turn.tween_property(_soap, "rotation:y", _soap.rotation.y + PI, 0.6)
		var line := "It lathers. It smells of the word lemon."
		if washes == 3:
			line = "The soap is the same size as before."
		elif washes > 5:
			line = "%d washes. The soap has not lost anything." % washes
		Captions.say(self, line))


func _make_toothbrush() -> void:
	var at := Vector3(-0.24, TOP, 0.28)
	lathe([Vector2(0.034, 0.0), Vector2(0.038, 0.1), Vector2(0.036, 0.1), Vector2(0.032, 0.006), Vector2(0.0, 0.005)], at, "#d8e8ec r0.05 a0.4")
	_brush = pivot(at + Vector3(0.012, 0.008, 0))
	_brush.rotation.z = -0.16
	rounded(Vector3(0.011, 0.17, 0.007), 0.003, Vector3(0, 0.085, 0), "#9fb0b8 r0.3", _brush)
	# The head is as long as the handle, and has bristles on both sides.
	rounded(Vector3(0.013, 0.12, 0.007), 0.003, Vector3(0, 0.225, 0), "#9fb0b8 r0.3", _brush)
	for row: int in 13:
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.011, 0.006, 0.011), Vector3(0, 0.172 + row * 0.0088, side * 0.009), "#f6f6f2 r0.9", _brush)
	merge_parts(_brush)
	handle("Brush your teeth", Vector3(0.12, 0.32, 0.12), at + Vector3(0.02, 0.15, 0), func(_player: Player) -> void:
		if _busy:
			return
		_busy = true
		sound(S + "teeth", at + Vector3(0, 0.3, 0.2), -9.0)
		_brush.hide()
		await get_tree().create_timer(2.2, false).timeout
		_brush.show()
		_busy = false
		Captions.say(self, "It was made for something with more teeth." if not _brushed else "There are bristles left over.")
		_brushed = true)


func _make_razor() -> void:
	var at := Vector3(0.25, TOP, 0.28)
	var set_of := pivot(at)
	# The stand holds the brush, and the razor lies in front.
	lathe([Vector2(0.0, 0.0), Vector2(0.036, 0.0), Vector2(0.034, 0.008), Vector2(0.008, 0.014), Vector2(0.006, 0.06), Vector2(0.026, 0.066), Vector2(0.0, 0.07)], Vector3.ZERO, GOLD, set_of)
	lathe([Vector2(0.0, 0.0), Vector2(0.013, 0.0), Vector2(0.016, 0.02), Vector2(0.011, 0.045), Vector2(0.016, 0.05), Vector2(0.024, 0.085), Vector2(0.018, 0.1), Vector2(0.0, 0.106)], Vector3(0, 0.068, 0), "#ece4d2 r0.6", set_of)
	var razor := pivot(Vector3(0.0, 0.008, 0.08), set_of)
	razor.rotation.y = 0.25
	make_razor(self, razor)
	merge_parts(set_of)
	handle("Shave", Vector3(0.18, 0.2, 0.2), at + Vector3(0, 0.08, 0.04), func(player: Player) -> void:
		var glass := get_tree().get_first_node_in_group(WhiteRoomBathMirror.GROUP) as WhiteRoomBathMirror
		if glass != null:
			glass.shave(player))


## A safety razor lying along X, its head at +X.
static func make_razor(maker: Prop, parent: Node3D) -> void:
	maker.tube([Vector3(-0.05, 0, 0), Vector3(0.04, 0, 0)] as Array[Vector3], 0.0055, GOLD, parent)
	maker.rounded(Vector3(0.012, 0.009, 0.044), 0.003, Vector3(0.044, 0, 0), GOLD, parent)
