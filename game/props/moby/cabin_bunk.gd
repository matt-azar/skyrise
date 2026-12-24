class_name MobyCabinBunk
extends Prop
## A berth to lie down in: a mate's bunk, or the captain's swinging cot. Closing
## the eyes shows a dream. The still parts are the prop's boxes, except the cot's.

const BUNK := "[Space]  Close your eyes      [Esc]  Get up"

@export var top := 0.62 ## Of the bedding.
@export var size := Vector2(1.85, 0.72)
@export var head := -1.0 ## Which end the pillow is at, in x.
@export var swings := false
## Each: what is said lying down, and then the dreams in turn.
@export var settling := ""
@export var dreams: PackedStringArray = []
## Lines of data/voices/moby_cabin.json spoken in the dream instead, in order.
@export var spoken: PackedStringArray = []
## Shows Stubb's pyramid at the foot of the bed.
@export var pyramid := false
@export var prompt := "Lie down"

var asleep := false

var _station: PropStation
var _cot: Node3D
var _view_home: Transform3D
var _next := 0
var _night := 0
var _layer: CanvasLayer
var _dream: MobyCabinPyramid
var _voice: Voice


func _ready() -> void:
	if swings:
		_cot = pivot(Vector3(0, 2.5, 0))
		part(HotelParts.shared("moby_captains_cot", _hammock), Vector3(0, -2.5, 0), _cot)
	var eye := Vector3(head * (size.x / 2.0 - 0.28), top + 0.24, 0.02)
	_station = station(prompt, BUNK, Vector3(size.x, 0.3, size.y), Vector3(0, top - 0.08, 0), eye, Vector3(-head * size.x * 0.75, top + 0.42, 0.12))
	_station.field_of_view = 78.0
	_station.began.connect(func() -> void:
		_night += 1
		sound("moby_cabin_cot", Vector3(0, top, 0), -6.0)
		if not settling.is_empty():
			Captions.say(self, settling))
	_station.finished.connect(_wake.bind(true))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and not asleep:
			_sleep())
	if not spoken.is_empty():
		_voice = Voice.add_to(self, Vector3(-head * 0.8, top + 0.9, 0.3))
	if swings:
		_view_home = _station.view.transform
	set_process(swings)


## The captain's cot: a canvas box slung from the beams, and every rag in it tied in knots.
func _hammock() -> Array:
	const SAIL := "moby_canvas_loose"
	const LINE := "#8f7a55 r0.95"
	var x := size.x / 2.0
	var z := size.y / 2.0
	var parts: Array = [HotelParts.box(size.x, 0.02, size.y, 0, top - 0.26, 0, SAIL), HotelParts.box(size.x - 0.06, 0.1, size.y - 0.06, 0, top - 0.24, 0, "#b8ab8c r0.95", 0.04)]
	for side: float in [-1.0, 1.0]:
		parts.append(HotelParts.box(size.x, 0.3, 0.018, 0, top - 0.26, side * z, SAIL, 0.006))
		parts.append(HotelParts.box(0.018, 0.3, size.y, side * x, top - 0.26, 0, SAIL, 0.006))
		parts.append(HotelParts.turned(HotelParts.cylinder(0.034, size.x + 0.08, 0, top + 0.03 - size.x / 2.0 - 0.04, side * z, "moby_beam_loose"), Vector3(0, 0, 90)))
		for i: int in 5: # The clews
			parts.append(HotelParts.tube([Vector3(side * x, top + 0.03, (i - 2) * z / 2.0), Vector3(side * x * 0.86, 2.3, (i - 2) * 0.012)], 0.0045, LINE))
		parts.append(HotelParts.tube([Vector3(side * x * 0.86, 2.28, 0), Vector3(side * x * 0.86, 2.5, 0)], 0.012, LINE))
		parts.append([Shapes.sphere(Vector3(0.05, 0.045, 0.05), Blocks.material(LINE), 10), Transform3D(Basis.IDENTITY, Vector3(side * x * 0.86, 2.3, 0))])
	# A pillow beaten flat, and the coverlet tied almost into knots
	parts.append(HotelParts.turned(HotelParts.box(0.36, 0.1, 0.5, head * (x - 0.24), top - 0.16, 0, "#c9bd9f r0.95", 0.045), Vector3(0, 6, head * -5)))
	var twist: Array[Vector3] = []
	for i: int in 30:
		var t := i / 29.0
		twist.append(Vector3(-head * lerpf(-0.12, x - 0.16, t), top - 0.09 + 0.045 * sin(t * 13.0), 0.19 * sin(t * 8.0 + 0.5)))
	parts.append(HotelParts.tube(twist, 0.055, "#4d5560 r0.95"))
	var sheet: Array[Vector3] = []
	for i: int in 26:
		var t := i / 25.0
		sheet.append(Vector3(-head * lerpf(0.1, x - 0.1, t), top - 0.1 + 0.05 * cos(t * 11.0), 0.2 * cos(t * 9.0)))
	parts.append(HotelParts.tube(sheet, 0.045, "#cabfa5 r0.95"))
	for i: int in 3: # What is left of it lies in heaps
		parts.append(HotelParts.turned(HotelParts.box(0.46, 0.07, 0.42, -head * (0.05 + 0.26 * i), top - 0.165 + 0.012 * i, 0.05 * (i - 1), ["#4d5560 r0.95", "#cabfa5 r0.95", "#454d58 r0.95"][i], 0.034), Vector3(4 * (i - 1), 25 * i - 20, 5)))
	for t: float in [0.3, 0.72]:
		parts.append([Shapes.sphere(Vector3(0.17, 0.12, 0.15), Blocks.material("#4d5560 r0.95"), 12), Transform3D(Basis.IDENTITY, Vector3(-head * lerpf(-0.12, x - 0.16, t), top - 0.05, 0.19 * sin(t * 8.0 + 0.5)))])
	return parts


func _process(_delta: float) -> void:
	var player := MobyCabinKit.player_near(self)
	if player == null or player.global_position.distance_squared_to(global_position) > 80.0:
		return
	var lean := sin(Engine.get_physics_frames() / 60.0 * 1.4 + 1.0) * (0.045 if not _station.in_use() else 0.075)
	_cot.rotation.x = lean
	_station.view.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0, 0)) * _swung(lean)


func _swung(lean: float) -> Transform3D:
	var hook := Vector3(0, 2.5, 0) - _station.position
	return Transform3D(Basis.IDENTITY, hook) * Transform3D(Basis(Vector3.RIGHT, lean), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -hook) * _view_home


func _sleep() -> void:
	asleep = true
	_night += 1
	var night := _night
	_station.say_hint("[Esc]  Wake up")
	Captions.hush(self)
	_layer = CanvasLayer.new()
	_layer.layer = 0 # Under the words.
	var dark := ColorRect.new()
	dark.color = Color("050608")
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.modulate.a = 0.0
	_layer.add_child(dark)
	add_child(_layer)
	sound("moby_cabin_dream", Vector3(0, top + 0.4, 0), -10.0)
	create_tween().tween_property(dark, "modulate:a", 1.0, 1.6)
	if not await _still(1.9, night):
		return
	if pyramid:
		await _stubbs_dream(dark, night)
	elif not dreams.is_empty():
		Captions.say(self, dreams[_next % dreams.size()], 5.5)
		_next += 1
		await _still(6.0, night)
	if night == _night and is_inside_tree():
		create_tween().tween_property(dark, "modulate:a", 0.0, 1.4)
		if await _still(1.4, night):
			_wake(false)
			_station.say_hint(BUNK)


## The old man's leg, the pyramid, and the merman's good advice (chapter 31).
func _stubbs_dream(dark: ColorRect, night: int) -> void:
	_dream = MobyCabinPyramid.new()
	_dream.position = Vector3(-head * size.x * 0.52, top + 0.02, 0.0)
	add_child(_dream)
	_dream.kicked.connect(func() -> void: sound("moby_cabin_kick", _dream.position, -3.0, randf_range(0.95, 1.05)))
	create_tween().tween_property(dark, "modulate:a", 0.35, 1.5)
	for line: String in spoken:
		if not await _still(0.5, night):
			return
		_voice.speak("moby_cabin/" + line)
		while _voice.is_speaking():
			if not await _still(0.2, night):
				return
	create_tween().tween_property(dark, "modulate:a", 1.0, 0.8)
	if await _still(0.9, night):
		_dream.queue_free()
		_dream = null
		Captions.say(self, "“I snored; rolled over; and there I was in my hammock!”")


func _still(seconds: float, night: int) -> bool:
	await get_tree().create_timer(seconds, false).timeout
	return is_inside_tree() and night == _night and _station.in_use()


func _wake(rising: bool) -> void:
	_night += 1
	asleep = false
	_station.hint = BUNK
	if _layer != null:
		_layer.queue_free()
		_layer = null
	if _dream != null:
		_dream.queue_free()
		_dream = null
	if _voice != null and _voice.is_speaking():
		_voice.quiet()
	if rising and is_inside_tree():
		sound("moby_cabin_cot", Vector3(0, top, 0), -10.0, 1.15)
