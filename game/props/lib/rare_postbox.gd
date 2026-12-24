extends Prop
## A letter box in the wall. What is posted is answered, once nobody has been
## looking at it for a while.

const ANSWERS: Array[String] = [
	"“Whoever you are: she used to seal hers with the lantern too. Yes. I will come to the door. C. L.”",
	"“Yours received. I had to row out for it. The light is on. The end of the pier is where you left it.”",
	"“Got it. I was standing eleven feet away. You could have said. But I liked it. Night desk.”",
	"“Your letter is important to us and has been placed on a floor. The Management.”",
	"“You were right about most of it. Keep the books. Keep the other thing, too. You, later.”",
]
const WAIT := 25.0

var waiting: Array[int] = []
var _here := -1
var _answer: Node3D
var _answer_handle: Interactable
var _layer := 0
var _timer: Timer


func _ready() -> void:
	remember()
	var iron := "#4a6b60 r0.6 m0.4"
	part(Ironwork.join([[Ironwork.box(Vector3(0.3, 0.42, 0.14), 0.02, "#22355c r0.45"), Vector3(0, 0, 0.07)], [Ironwork.box(Vector3(0.33, 0.03, 0.17), 0.01, iron), Vector3(0, 0.215, 0.08)], [Ironwork.box(Vector3(0.33, 0.03, 0.17), 0.01, iron), Vector3(0, -0.215, 0.08)],
		[Ironwork.box(Vector3(0.22, 0.045, 0.012), 0.004, "lib_brass_loose"), Vector3(0, 0.12, 0.143)], [Ironwork.box(Vector3(0.19, 0.014, 0.004), 0.0, "#0b0a0a r0.9"), Vector3(0, 0.12, 0.15)],
		[Ironwork.box(Vector3(0.24, 0.012, 0.1), 0.003, "lib_brass_loose"), Vector3(0, -0.13, 0.19)]]), Vector3.ZERO)
	words("LETTERS", 0.028, Vector3(0, 0.055, 0.1415), Color("c9a55a"), "serif_bold").visibility_range_end = 7.0
	words("6   2   10", 0.019, Vector3(0, 0.005, 0.1415), Color("c9a55a"), "serif").visibility_range_end = 5.0
	handle("Post a letter", Vector3(0.32, 0.26, 0.18), Vector3(0, 0.09, 0.09), _post)
	_answer = pivot(Vector3(0, -0.09, 0.185))
	part(Ironwork.join([[Ironwork.box(Vector3(0.15, 0.09, 0.004), 0.0, "#d9c9a0 r0.95 g0.05"), Vector3.ZERO], [Shapes.sphere(Vector3(0.022, 0.022, 0.006), Blocks.material("#7d1016 r0.3"), 14), Vector3(0, 0.005, 0.003)]]), Vector3.ZERO, _answer)
	_answer.rotation.x = deg_to_rad(-12)
	_answer_handle = handle("Open the answer", Vector3(0.18, 0.12, 0.08), Vector3(0, -0.09, 0.2), _open)
	_layer = _answer_handle.collision_layer
	_timer = Timer.new()
	_timer.wait_time = WAIT
	_timer.one_shot = true
	_timer.timeout.connect(_deliver)
	add_child(_timer)
	_show()


func capture() -> Dictionary:
	return {"waiting": waiting, "here": _here}


func restore(state: Dictionary) -> void:
	waiting.clear()
	for one: Variant in state.get("waiting", []):
		waiting.append(clampi(int(one), 0, ANSWERS.size() - 1))
	_here = clampi(int(state.get("here", -1)), -1, ANSWERS.size() - 1)
	_show()
	if not waiting.is_empty():
		_timer.start()


func has_answer() -> bool:
	return _here >= 0


func _show() -> void:
	_answer.visible = _here >= 0
	_answer_handle.collision_layer = _layer if _here >= 0 else 0


func _post(player: Player) -> void:
	var item := Hands.of(player).item
	if item == null or item.id != &"rare_letter":
		Captions.say(self, "It takes sealed letters only. There is wax at the desk.", 3.0)
		return
	waiting.append(int(item.data.to))
	Hands.of(player).discard()
	sound("lib_rare_post", Vector3(0, 0.1, 0.1), -4.0)
	Captions.say(self, "It falls a long way. It falls further than the box is deep.", 3.5)
	if _timer.is_stopped():
		_timer.start()


## The answer arrives while nobody looks.
func _deliver() -> void:
	var library := Lanthorn.of(self)
	if _here < 0 and not waiting.is_empty() and (library == null or not library.is_watched(global_position)):
		_here = waiting.pop_front()
		_show()
	if not waiting.is_empty():
		_timer.start(2.0 if _here < 0 else WAIT)


func _open(_player: Player) -> void:
	var said := ANSWERS[_here]
	_here = -1
	sound("lib_rare_parchment", Vector3(0, -0.1, 0.2), -8.0, 1.2)
	Captions.say(self, said, 8.0)
	_show()
