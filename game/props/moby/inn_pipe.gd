class_name MobyInnPipe
extends Prop
## The tomahawk that is also a pipe. Each puff brings back a little more of what
## Queequeg told by it, in the dark: the story of Rokovoko.

const LINES := 9

var told := 0

var _pipe: MeshInstance3D
var _handle: Interactable
var _voice: Voice


func _ready() -> void:
	remember()
	_pipe = MobyInnParts.add(self, "pipe", Vector3(0, 0.035, 0))
	_pipe.rotation = Vector3(PI / 2.0 - 0.1, 0.2, 0)
	_handle = handle("Take up the pipe", Vector3(0.5, 0.12, 0.16), Vector3(0, 0.05, 0), _on_used)


func capture() -> Variant:
	return told


func restore(state: Variant) -> void:
	told = int(state)


func _on_used(player: Player) -> void:
	if Hands.has(self, "tomahawk_pipe"):
		Hands.of(player).discard()
		return
	if not _pipe.visible:
		return
	var held := Held.new(&"tomahawk_pipe", "Tomahawk pipe", Vector3(0.46, 0.2, 0.06))
	var model := MobyInnParts.loose("pipe")
	held.add_child(model)
	var smoke := CPUParticles3D.new()
	smoke.position = Vector3(0.18, 0.10, 0)
	smoke.amount = 9
	smoke.lifetime = 3.2
	smoke.one_shot = true
	smoke.emitting = false
	smoke.explosiveness = 0.35
	smoke.local_coords = false
	smoke.direction = Vector3(0, 1, 0)
	smoke.spread = 16.0
	smoke.gravity = Vector3(0, 0.05, 0)
	smoke.initial_velocity_min = 0.12
	smoke.initial_velocity_max = 0.26
	smoke.scale_amount_min = 0.12
	smoke.scale_amount_max = 0.45
	smoke.mesh = MobyInnParts.puff()
	smoke.color_ramp = MobyInnParts.fading(0.32)
	held.add_child(smoke)
	held.pose = Transform3D(Basis.from_euler(Vector3(0, 0.95, 0.12)), Vector3(0.10, -0.20, -0.42))
	held.verb = "Puff"
	held.on_use = func(by: Player) -> void: _puff(by, smoke)
	_voice = Voice.add_to(held, Vector3.ZERO, -4.0)
	Hands.of(player).take(held)
	held.tree_exited.connect(_on_gone, CONNECT_ONE_SHOT)
	_pipe.hide()
	_handle.prompt = "Put down the pipe"
	Captions.say(self, "“He quietly offered me a puff.” It is still lit. The other end is still sharp.")


func _puff(by: Player, smoke: CPUParticles3D) -> void:
	if smoke.emitting and _voice.is_speaking():
		return
	smoke.restart()
	Sounds.play(by.camera, "moby_inn_puff", Vector3(0, -0.1, -0.3), -8.0, randf_range(0.95, 1.05))
	if _voice.is_speaking():
		return
	_voice.speak("moby_inn/story_%d" % (told % LINES + 1))
	told += 1
	if told == LINES:
		fact("moby_inn_story")


func _on_gone() -> void:
	if is_inside_tree():
		_back.call_deferred()


func _back() -> void:
	_pipe.show()
	_handle.prompt = "Take up the pipe"
