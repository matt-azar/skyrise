class_name HauntedStudyOffers
extends HauntedProp
## The company's later offers, and the stamp she kept for them. Each press
## stamps the one on top. The last one is different.

const PAPER := Vector3(0.19, 0.0016, 0.25)

var answered := 0

var _stamp: Node3D
var _top: Node3D
var _words: Label3D
var _mark: Label3D
var _pile: Node3D
var _handle: Interactable
var _busy := false


func _ready() -> void:
	remember()
	_pile = pivot(Vector3(0.27, 0, 0))
	for i: int in 9:
		var sheet := box(PAPER, Vector3(sin(i * 2.1) * 0.006, 0.001 + i * 0.002, cos(i * 1.7) * 0.005), "#e2dac2 r0.95", _pile)
		sheet.rotation.y = sin(i * 3.7) * 0.07
	_top = pivot(Vector3.ZERO)
	for i: int in 4:
		box(PAPER, Vector3(0, 0.001 + i * 0.0018, 0), "#e8e0ca r0.95", _top)
	words("MERIDIAN & LEXINGTON", 0.011, Vector3(0, 0.0082, -0.095), Color("2a2622"), "typed", _top).rotation.x = -PI / 2.0
	words("recd. 1932, from nobody", 0.0095, Vector3(0, 0.0082, -0.078), Color("2a2622"), "typed", _top).rotation.x = -PI / 2.0
	_words = words("", 0.0135, Vector3(0, 0.0082, -0.03), Color("2a2622"), "typed", _top)
	_words.rotation.x = -PI / 2.0
	_words.width = 0.16 / _words.pixel_size
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mark = words("NO", 0.06, Vector3(0.02, 0.0086, 0.06), Color(0.66, 0.12, 0.1, 0.0), "serif_bold", _top)
	_mark.rotation = Vector3(-PI / 2.0, 0.2, 0)
	_stamp = pivot(Vector3(-0.17, 0.0, 0.03))
	box(Vector3(0.09, 0.022, 0.05), Vector3(0, 0.011, 0), "haunted_wood", _stamp)
	lathe([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.009, 0.02), Vector2(0.018, 0.045), Vector2(0.014, 0.06), Vector2(0, 0.065)], Vector3(0, 0.022, 0), "haunted_wood", _stamp)
	rounded(Vector3(0.11, 0.012, 0.07), 0.004, Vector3(-0.17, 0.004, -0.07), "#5a1512 r0.9") # The ink pad.
	_handle = handle("Answer the offer", Vector3(0.42, 0.12, 0.27), Vector3(-0.06, 0.05, 0), func(_player: Player) -> void: answer())
	_show()


func capture() -> Variant:
	return answered


func restore(state: Variant) -> void:
	answered = int(state)
	_show()


func _show() -> void:
	var offers := HauntedStudy.words("offers") as Array
	var over := answered >= offers.size()
	_words.text = "No. 42. May I sit with you?" if over else String(offers[answered][0])
	_mark.modulate.a = 0.0
	_pile.scale.y = 1.0 + answered * 0.12


func answer() -> void:
	if _busy:
		return
	_busy = true
	var over := answered >= (HauntedStudy.words("offers") as Array).size()
	var home := Vector3(-0.17, 0.0, 0.03)
	var down := create_tween().set_trans(Tween.TRANS_SINE)
	down.tween_property(_stamp, ^"position", Vector3(0.02, 0.13, 0.06), 0.3)
	if over:
		down.tween_property(_stamp, ^"position", Vector3(0.02, 0.06, 0.06), 0.5)
		down.tween_property(_stamp, ^"position", Vector3(0.022, 0.065, 0.06), 0.12)
		down.tween_property(_stamp, ^"position", Vector3(0.018, 0.06, 0.06), 0.12)
		down.tween_property(_stamp, ^"position", home, 0.8)
		Captions.say(self, String(HauntedStudy.words("offers_end")), 5.0)
		await down.finished
		_busy = false
		return
	down.tween_property(_stamp, ^"position", Vector3(0.02, 0.008, 0.06), 0.09)
	await down.finished
	if not is_inside_tree():
		return
	sound("hotel_stamp", Vector3(0, 0.02, 0.05), -2.0, 0.9)
	_mark.modulate.a = 0.85
	Captions.say(self, _words.text, 2.6)
	var back := create_tween().set_trans(Tween.TRANS_SINE)
	back.tween_property(_stamp, ^"position", home, 0.35)
	back.tween_interval(0.9)
	back.tween_property(_top, ^"position", Vector3(0.27, 0.03, 0), 0.4)
	await back.finished
	if not is_inside_tree():
		return
	sound("page", Vector3(0.27, 0, 0), -12.0)
	_top.position = Vector3.ZERO
	answered += 1
	_show()
	_busy = false
