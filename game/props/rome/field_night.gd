class_name RomeFieldNight
extends Prop
## "And I am Brutus, Marcus Brutus, I." Act 5, scene 4: soldiers are hunting Brutus by
## torchlight along the hills, and Lucilius stands in the dark and says he is Brutus, so that
## they come to him instead. Turn, and call to the torches before they reach the small light.
## It looks north (-Z). Nobody can lose it: Brutus has always gone on by then.

const COUNT := 6
const LONG := 40.0
const BREATH := 2.1
const WEST := -1.7
const EAST := 3.3
const WALL := -5.3
const EYE := Vector3(0, 1.6, 0.35)
const LINES: Array[String] = ["i_am_brutus", "know_me", "son_of_cato"]


class Torch:
	var node: MeshInstance3D
	var x: float
	var near := 0.0 # 0 along the hills, 1 beside the player.
	var called := 0.0 # Seconds it still comes this way.
	var pace: float


var post: PropStation
var best := 0

var _torches: Array[Torch] = []
var _lamp: MeshInstance3D
var _turn := 0.0
var _clock := 0.0
var _breath := 0.0
var _last := -1
var _found := false
var _over := false
var _asking := false
var _voice: Voice
var _far: Voice
var _after: Array[Callable] = []
var _wait := 0.0


func _ready() -> void:
	post = station("Say you are Brutus", "A D: turn     1, 2, 3: call out     Esc: leave", Vector3(0.6, 0.8, 0.4), Vector3(0, 0.95, -0.35), EYE, Vector3(0, 1.2, -5))
	post.field_of_view = 58.0
	post.began.connect(_begin)
	post.finished.connect(_leave)
	post.pressed.connect(_on_pressed)
	for i: int in COUNT:
		var torch := Torch.new()
		torch.node = RomeFlame.add(self, Vector3.ZERO, 0.1)
		torch.node.visible = false
		_torches.append(torch)
	_lamp = ball(0.014, Vector3(EAST, 1.0, WALL), "#ffe9c4 g2.5")
	_voice = Voice.add_to(self, Vector3(0, 1.5, 0))
	_far = Voice.add_to(self, Vector3(0.5, 1.3, -4))
	_far.earshot = 14.0
	remember()
	set_process(false)


func capture() -> Dictionary:
	return {"best": best}


func restore(state: Dictionary) -> void:
	best = int(state.get("best", 0))


func _begin() -> void:
	_clock = 0.0
	_breath = 0.0
	_last = -1
	_found = false
	_over = false
	_asking = false
	_turn = -0.15
	_after.clear()
	for i: int in COUNT:
		var torch := _torches[i]
		torch.x = WEST + 0.1 - i * 0.62 # They come over the hills one after another.
		torch.near = 0.0
		torch.called = 0.0
		torch.pace = 0.15 + 0.035 * ((i * 7) % 4)
		torch.node.visible = false
	sound("rome_field_alarum", Vector3(1, 1, -5), -4.0)
	_offer()
	Captions.say(self, "Torches, along the hills. They are looking for Brutus, and that small light is his.", 5.0)
	set_process(true)


func _offer() -> void:
	Captions.offer(self, LINES.map(func(id: String) -> String: return Voice.text_of("rome_field/" + id)))


func _leave() -> void:
	RomeField.ask_no_more(self)
	_after.clear()
	for torch: Torch in _torches:
		torch.node.visible = false
	_lamp.visible = true
	set_process(false)


func drawn() -> int:
	var count := 0
	for torch: Torch in _torches:
		count += int(torch.near >= 1.0)
	return count


func _process(delta: float) -> void:
	_turn = clampf(_turn - post.stick().x * delta * 0.9, -0.62, 0.4)
	post.view.transform = post.transform.affine_inverse() * Transform3D(Basis.from_euler(Vector3(-0.05, _turn, 0)), EYE)
	_wait -= delta
	if _wait <= 0.0 and not _after.is_empty():
		var step: Callable = _after.pop_front()
		_wait = step.call()
	_breath = maxf(_breath - delta, 0.0)
	if not _over:
		_clock += delta
	for i: int in COUNT:
		_walk(_torches[i], i, delta)
	_lamp.position.x = EAST + 0.25 * smoothstep(0.0, LONG, _clock)
	if not _over and (_clock > LONG or drawn() == COUNT):
		_close_in()


func _walk(torch: Torch, i: int, delta: float) -> void:
	if _over:
		torch.near = move_toward(torch.near, 1.0, delta * 0.45)
	elif torch.near >= 1.0:
		pass
	elif torch.called > 0.0:
		torch.called -= delta
		torch.near = move_toward(torch.near, 1.0, delta * 0.2)
	else:
		torch.near = move_toward(torch.near, 0.0, delta * 0.03)
		if torch.near < 0.35:
			torch.x += torch.pace * delta
		if torch.x > EAST - 0.1:
			torch.x = EAST - 0.1
			torch.called = 0.0
			if not _found:
				_found = true
				_lamp.visible = false
				Captions.say(self, "One of them has reached the light. It is only a lamp. Brutus has gone on.", 4.0)
	var home := (i - (COUNT - 1) / 2.0) * 0.42
	var far := Vector3(torch.x, 0.98 + 0.12 * sin(torch.x * 2.3 + i), WALL + 0.1)
	var here := Vector3(home, 1.22 + 0.06 * (i % 2), -2.1 - 0.25 * (i % 3))
	torch.node.position = far.lerp(here, torch.near) + Vector3(0, 0.012 * absf(sin(_clock * 5.0 + i)), 0)
	torch.node.scale = Vector3.ONE * lerpf(0.75, 2.0, torch.near)
	torch.node.visible = torch.x > WEST or _over


## Called with a line's number: any torch the player faces, more or less, turns this way.
func call_out(which: int) -> void:
	if _breath > 0.0 or _over:
		return
	_breath = BREATH
	_voice.speak("rome_field/" + LINES[which])
	var strength := 1.6 if which == _last else 3.4 # They have heard that one.
	_last = which
	for torch: Torch in _torches:
		if torch.near >= 1.0 or not torch.node.visible:
			continue
		var way := torch.node.position - EYE
		if absf(wrapf(atan2(-way.x, -way.z) - _turn, -PI, PI)) < 0.3:
			torch.called = maxf(torch.called, strength)


func _on_pressed(event: InputEvent) -> void:
	var which := Captions.picked(event)
	if _asking:
		if which in [0, 1]:
			_yield()
	elif which >= 0 and which < LINES.size():
		call_out(which)
	elif _over and _after.is_empty() and _wait <= 0.0 and event.is_action_pressed(&"fire"):
		_lamp.visible = true
		_begin()


## They have him, or think so.
func _close_in() -> void:
	var count := drawn()
	best = maxi(best, count)
	_over = true
	Captions.offer(self, [])
	for torch: Torch in _torches:
		torch.x = maxf(torch.x, WEST)
	_after.append(func() -> float: return 2.0)
	_after.append(func() -> float:
		_far.speak("rome_field/yield")
		return 2.4)
	_after.append(func() -> float:
		_asking = true
		Captions.offer(self, ["Only I yield to die.", "Kill Brutus, and be honour’d in his death."])
		return 0.0)


func _yield() -> void:
	_asking = false
	Captions.offer(self, [])
	for line: Array in [["noble_prisoner", 3.4], ["brutus_taken", 4.2], ["prize", 5.2], ["like_himself", 5.5]]:
		_after.append(func() -> float:
			(_voice if line[0] == "like_himself" else _far).speak("rome_field/" + line[0])
			return line[1])
	_after.append(func() -> float:
		var count := drawn()
		post.say_hint("%s     E: again     Esc: leave" % ("Every torch on the hills came to you." if best == COUNT else "%d of %d torches came at your voice. Brutus had time to sit down." % [best, COUNT]))
		if count > 0:
			Rome.play(self, "5.4")
		return 0.0)
