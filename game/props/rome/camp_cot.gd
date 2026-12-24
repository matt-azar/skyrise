class_name RomeCampCot
extends Prop
## A soldier's cot. Lie down, look at the canvas, and sleep if you like.

const HINT := "[Space]  Sleep      [W] [A] [S] [D]  Get up"

var slept := 0

var _bed: WhiteRoomLying
var _lids: ColorRect
var _layer: CanvasLayer
var _voice: Voice
var _sleeping := false
var _run := 0


func _ready() -> void:
	_voice = Voice.add_to(self, Vector3(0.5, 1.4, 1.4))
	_bed = WhiteRoomLying.new()
	_bed.name = "Station"
	_bed.prompt = "Lie down"
	_bed.hint = HINT
	_bed.position = Vector3(0, 0.5, 0)
	add_child(_bed)
	Blocks.add_shape(_bed, "Shape", Vector3(0.64, 0.24, 1.86), Vector3.ZERO)
	_bed.view = Marker3D.new()
	_bed.add_child(_bed.view)
	_bed.view.position = Vector3(0, 0.12, -0.7)
	_bed.began.connect(func() -> void:
		_bed.rest = global_basis * Basis.looking_at(Vector3(0.0, 0.75, 0.85), Vector3.UP)
		_bed.view.global_basis = _bed.rest)
	_bed.pressed.connect(func(event: InputEvent) -> void:
		if RomeCampKit.fire(event) and _bed.is_ready_for_more() and not _sleeping:
			_sleep())
	_bed.finished.connect(_wake)
	_layer = CanvasLayer.new()
	_layer.layer = 0
	_layer.visible = false
	add_child(_layer)
	_lids = ColorRect.new()
	_lids.color = Color(0.01, 0.008, 0.012, 0)
	_lids.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lids.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_lids)
	remember()


func _sleep() -> void:
	var run := _run
	_sleeping = true
	_layer.visible = true
	var close := create_tween().set_trans(Tween.TRANS_SINE)
	for to: float in [0.6, 0.2, 0.95, 0.7, 1.0]:
		close.tween_property(_lids, ^"color:a", to, 0.55)
	await close.finished
	if run != _run:
		return
	await get_tree().create_timer(1.2, false).timeout
	if run != _run:
		return
	sound("rome_camp_step", Vector3(0, 0, 2.4), -4.0)
	await get_tree().create_timer(1.6, false).timeout
	if run != _run:
		return
	slept += 1
	_voice.speak("rome_camp_guard/" + ("awake" if slept % 2 == 1 else "rise"))
	var open := create_tween().set_trans(Tween.TRANS_SINE)
	open.tween_property(_lids, ^"color:a", 0.0, 1.3)
	await open.finished
	if run != _run:
		return
	await get_tree().create_timer(3.0, false).timeout
	if run != _run:
		return
	_sleeping = false
	Captions.say(self, "You slept. Nobody is at the door. The fires across the plain have not moved.")


func _wake() -> void:
	_run += 1
	_sleeping = false
	_lids.color.a = 0.0
	_layer.visible = false


func capture() -> Dictionary:
	return {"slept": slept}


func restore(state: Dictionary) -> void:
	slept = int(state.get("slept", 0))
