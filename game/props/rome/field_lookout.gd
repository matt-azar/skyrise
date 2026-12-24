class_name RomeFieldLookout
extends Prop
## Pindarus on the hill. Act 5, scene 3: riders close on Titinius a long way off, by bad
## light, and somebody below wants to know what they are doing. They are his friends. What the
## player reports is up to them. Its origin is the top of the hill, and it looks east (+X).

enum { TAKEN = 1, FRIENDS = 2 }

const FAR := preload("res://game/props/rome/field_far.gdshader")
const WALL := 2.85 # Just short of the painted hills.
const EYE := Vector3(0.3, 1.3, 0)
const LOW := -0.56 # Where the riders are, from the hilltop.
const RIDE := 6.5
const CLOSED := 12.0
const SHOUT := 15.0
const ENDS := 19.0

var post: PropStation
var told := 0 # What was reported last, or 0.

var _clock := 0.0
var _looks := 0
var _said: Array[String] = []
var _asking := false
var _done := false
var _blur := 1.0
var _strain := 0.0
var _pan := 0.0
var _picture: ShaderMaterial
var _below: Voice
var _here: Voice
var _after: Array[Callable] = []
var _wait := 0.0


func _ready() -> void:
	post = station("Get higher, and look", "Hold E: strain your eyes     A D: look along the hills     Esc: come down", Vector3(0.8, 0.4, 0.6), Vector3(0.25, 0.28, 0), EYE, Vector3(WALL, LOW + 0.24, 0))
	var view := post.view.global_transform
	post.rotation.y = -PI / 2 # Used from the west, facing the riders.
	post.view.global_transform = view
	post.field_of_view = 21.0
	post.began.connect(_begin)
	post.finished.connect(_leave)
	post.pressed.connect(_on_pressed)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(3.0, 0.9)
	_picture = ShaderMaterial.new()
	_picture.shader = FAR
	sheet.material = _picture
	var node := part(sheet, Vector3(WALL, LOW + 0.45, 0))
	node.name = "Far"
	node.rotation.y = -PI / 2
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_below = Voice.add_to(self, Vector3(-1.6, -0.2, 1.8))
	_here = Voice.add_to(self, EYE)
	_place(0.0)
	remember()
	set_process(false)


func capture() -> Dictionary:
	return {"told": told}


func restore(state: Dictionary) -> void:
	told = clampi(int(state.get("told", 0)), 0, 2)


func _begin() -> void:
	_clock = 0.0
	_looks = 0
	_start_look()
	_below.speak("rome_field/thick")
	set_process(true)


func _start_look() -> void:
	_said.clear()
	_asking = false
	_done = false
	_after.clear()
	_blur = 1.0
	_strain = 0.0


func _leave() -> void:
	RomeField.ask_no_more(self)
	_asking = false
	_after.clear()
	_place(0.0)
	set_process(false)


func _process(delta: float) -> void:
	_clock += delta
	# Straining clears the sight for a few seconds, and then the eyes water.
	_strain = clampf(_strain + (delta if post.is_held() else -delta * 1.2), 0.0, 4.0)
	var clear := smoothstep(0.0, 1.0, _strain) * (1.0 - smoothstep(2.8, 4.0, _strain))
	_blur = lerpf(_blur, 1.0 - 0.94 * clear, 1.0 - exp(-6.0 * delta))
	_picture.set_shader_parameter(&"blur", _blur)
	_pan = clampf(_pan + post.stick().x * delta * 0.35, -0.75, 0.75)
	var focus := Vector3(WALL, LOW + 0.24, _pan)
	post.view.transform = post.transform.affine_inverse() * Transform3D(Basis.looking_at(focus - EYE, Vector3.UP), EYE)
	_place(_clock)
	if _clock > RIDE and _once("enclosed"):
		_here.speak("rome_field/enclosed")
	if _clock > SHOUT and _once("cheer"):
		sound("rome_field_cheer", Vector3(WALL, 0, 0), 2.0)
	if _clock > SHOUT + 2.4 and _once("news"):
		_below.speak("rome_field/news")
		_asking = true
		Captions.offer(self, ["He is taken.", "They are his friends. He has a wreath on.", "I cannot tell. Let me look again."])
	_wait -= delta
	if _wait <= 0.0 and not _after.is_empty():
		var step: Callable = _after.pop_front()
		_wait = step.call()


func _once(what: String) -> bool:
	if what in _said:
		return false
	_said.append(what)
	return true


## Puts the riders where they are at a moment of the ride. x runs south along the wall.
func _place(time: float) -> void:
	var riders := PackedVector4Array()
	var ride := smoothstep(0.0, CLOSED, time)
	var middle := lerpf(-1.05, 0.1, ride)
	var small := 0.115
	riders.append(Vector4(middle, 0.13, small, 1.0 if time > CLOSED + 0.8 else 0.0))
	for i: int in 8:
		var side := 1.0 if i % 2 == 0 else -1.0
		var rank := i / 2 + 1
		var start := middle + side * (0.7 + rank * 0.4) + (0.5 if side > 0.0 else 0.0)
		var close := smoothstep(2.0 + rank * 0.5, CLOSED + rank * 0.4, time)
		var stop := middle + side * (0.13 + rank * 0.135)
		riders.append(Vector4(lerpf(start, stop, close), 0.13 - (0.035 if i % 4 < 2 else -0.03), small * (1.08 if i % 4 < 2 else 0.92), 1.0 if time > SHOUT - 0.8 + rank * 0.2 and rank < 3 else 0.0))
	_picture.set_shader_parameter(&"riders", riders)
	_picture.set_shader_parameter(&"cheer", smoothstep(SHOUT, SHOUT + 0.5, time))
	_picture.set_shader_parameter(&"wreath", smoothstep(SHOUT + 0.2, SHOUT + 0.8, time))


func _on_pressed(event: InputEvent) -> void:
	if _done and event.is_action_pressed(&"fire") and _after.is_empty() and _wait <= 0.0:
		_clock = 0.0
		_start_look()
		return
	if not _asking:
		return
	var which := Captions.picked(event)
	if which < 0 or which > 2:
		return
	_asking = false
	Captions.offer(self, [])
	if which == 2:
		_looks += 1
		if _looks < 2:
			Captions.say(self, "Look, then. It is getting no lighter.")
			_start_look()
			_clock = CLOSED - 3.0
			_said.append("enclosed")
			return
		_report(TAKEN, "Cassius decides for himself. He never did like waiting.")
		return
	_report(TAKEN if which == 0 else FRIENDS, "")


func _report(what: int, instead: String) -> void:
	told = what
	_done = true
	if instead.is_empty() and what == TAKEN:
		_here.speak("rome_field/taken")
	elif not instead.is_empty():
		Captions.say(self, instead, 3.5)
	else:
		Captions.say(self, "They are his friends, my lord.", 3.0)
	_after.append(func() -> float: return 2.0)
	if what == TAKEN:
		_after.append(func() -> float:
			_below.speak("rome_field/come_down")
			return 3.4)
		_after.append(func() -> float:
			_below.speak("rome_field/error")
			return 8.0)
	else:
		_after.append(func() -> float:
			Captions.say(self, "It is quiet below. The next line in the book is Cassius’s, and for once he has nothing to say.", 6.0)
			return 6.2)
		_after.append(func() -> float:
			_below.speak("rome_field/friends")
			return 7.0)
	_after.append(func() -> float:
		post.say_hint("Somebody has left a wreath by Cassius’s stone     E: look again     Esc: come down")
		return 0.0)
	var rome := Rome.of(self)
	if rome != null:
		rome.memory["pindarus"] = "taken" if what == TAKEN else "friends"
		rome.tell(&"pindarus", {"said": rome.memory["pindarus"]})
	Rome.play(self, "5.3")
