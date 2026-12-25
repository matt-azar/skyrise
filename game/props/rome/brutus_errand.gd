extends Prop
## Lucius' sandals, by the street door. Send him to the Capitol, and they are gone when
## nobody looks. Later they are back, and dusty.

const HOME := 0
const LEAVING := 1
const AWAY := 2
const BACK := 3
const RETURNS := 14.0
const NEWS: Array[String] = [
	"Lucius has been to the Capitol and back. He had no message to carry.",
	"Lucius has been there and back again. He has no news.",
	"There is marble dust on the sandals. Lucius went as far as the Capitol steps.",
]

var state := HOME
var errands := 0

var _pair: Node3D
var _dust: Node3D
var _use: Interactable
var _voice: Voice
var _wait := 0.0


func _ready() -> void:
	_pair = pivot(Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		var one := pivot(Vector3(side * 0.07, 0.012, 0.02 * side), _pair)
		one.rotation.y = side * -0.12
		var sole := part(Shapes.prism(PackedVector2Array([Vector2(-0.028, -0.11), Vector2(0.026, -0.11), Vector2(0.038, 0.03), Vector2(0.034, 0.09), Vector2(0.004, 0.12), Vector2(-0.034, 0.085), Vector2(-0.034, 0.0)]), 0.012, Blocks.material("#6b4526 r0.85")), Vector3(0, 0.006, 0), one)
		sole.rotation.x = -PI / 2.0
		for z: float in [-0.06, 0.03]:
			tube([Vector3(-0.034, 0.012, z), Vector3(-0.026, 0.05, z - 0.005), Vector3(0.026, 0.05, z - 0.005), Vector3(0.034, 0.012, z)], 0.005, "#4a2c18 r0.8", one)
	_dust = pivot(Vector3.ZERO)
	for i: int in 5: # Where he came in.
		cylinder(0.045, 0.002, Vector3(0.12 - i * 0.16, 0.001, 0.36 + 0.1 * (i % 2)), "#b9ad94 r1 a0.45", _dust).scale = Vector3(1.5, 1, 0.8)
	_use = handle("", Vector3(0.36, 0.2, 0.36), Vector3(0, 0.08, 0), _used)
	_voice = Voice.add_to(self, Vector3(0, 1.3, 0.3), -4.0)
	remember()
	_show()


func capture() -> Dictionary:
	return {"state": state, "errands": errands}


func restore(saved: Dictionary) -> void:
	state = int(saved.get("state", HOME))
	errands = int(saved.get("errands", 0))
	if state == LEAVING:
		state = HOME
	_wait = 2.0
	_show()


func _show() -> void:
	_pair.visible = state != AWAY
	_dust.visible = state == BACK
	RomeBrutusModels.allow(_use, state != AWAY)
	_use.prompt = "Ask Lucius for news" if state == BACK else "Send Lucius to the Capitol"
	set_process(state == AWAY)


func _used(_player: Player) -> void:
	if state == BACK:
		Captions.say(self, NEWS[mini(errands, NEWS.size()) - 1])
		state = HOME
		_show()
	elif state == HOME:
		state = LEAVING
		_voice.speak("rome_brutus/errand")
		var rome := Rome.of(self)
		if rome == null:
			return
		await get_tree().create_timer(2.0, false).timeout
		rome.when_unseen(self, Vector3(0, 0.1, 0), func() -> void:
			state = AWAY
			_wait = RETURNS
			sound("step_hard_2", Vector3.ZERO, -14.0, 1.2)
			_show())


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	set_process(false)
	var rome := Rome.of(self)
	if rome != null:
		rome.when_unseen(self, Vector3(0, 0.1, 0), func() -> void:
			if state == AWAY:
				state = BACK
				errands += 1
				_show())
