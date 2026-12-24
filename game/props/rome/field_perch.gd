class_name RomeFieldPerch
extends Prop
## The ensign where two mighty eagles rode from Sardis, "gorging and feeding from our
## soldiers' hands". They went this morning. There is still meat in the bucket, and
## something does come for it, when nobody is looking.

const RAVEN := "res://art/models/rome_field_raven/rome_field_raven.glb"
const BAR := 1.72
const MOST := 2

var fed := false
var birds := 0

var _meat: Node3D
var _ravens: Array[Node3D] = []
var _handle: Interactable
var _voice: Voice
var _next := 6.0


func _ready() -> void:
	_meat = pivot(Vector3(0, 1.02, 0.2))
	for at: Vector3 in [Vector3(-0.05, 0, 0), Vector3(0.04, 0, 0.03), Vector3(0.0, 0.012, -0.03)]:
		rounded(Vector3(0.06, 0.022, 0.04), 0.009, at + Vector3.UP * 0.012, "#5a1f1b r0.5", _meat)
	for i: int in MOST:
		var bird := (load(RAVEN) as PackedScene).instantiate() as Node3D
		bird.position = Vector3(-0.3 + i * 0.62, BAR + 0.018, 0)
		bird.rotation.y = 0.5 - i * 1.3
		add_child(bird)
		for node: Node in bird.find_children("*", "MeshInstance3D", true, false):
			(node as MeshInstance3D).material_override = Blocks.material("#101016 r0.4")
		Blocks.light_from_probes(bird)
		_ravens.append(bird)
	_handle = handle("Put out meat for the eagles", Vector3(0.5, 0.35, 0.4), Vector3(0, 1.05, 0.2), _on_used)
	_voice = Voice.add_to(self, Vector3(0, 1.7, 0))
	remember()
	_show()


func capture() -> Dictionary:
	return {"fed": fed, "birds": birds}


func restore(state: Dictionary) -> void:
	fed = bool(state.get("fed", false))
	birds = clampi(int(state.get("birds", 0)), 0, MOST)
	_show()


func _on_used(_player: Player) -> void:
	if birds > 0: # They go up all at once.
		birds = 0
		fed = false
		sound("rome_field_wings", Vector3(0, BAR, 0))
		sound("rome_field_crow", Vector3(0, BAR + 0.5, 0), -2.0, 1.05)
	elif not fed:
		fed = true
		sound("bite", Vector3(0, 1, 0.2), -14.0, 0.7)
		_voice.speak("rome_field/eagles")
		_next = 5.0
	else:
		Captions.say(self, "No birds come while you are standing here.")
	_show()


func _process(delta: float) -> void:
	_next -= delta
	if _next > 0.0:
		return
	_next = 4.0
	var rome := Rome.of(self)
	if not fed or birds >= MOST or rome == null or rome.is_watched(to_global(Vector3(0, BAR, 0))):
		if birds > 0 and randf() < 0.12:
			sound("rome_field_crow", Vector3(0, BAR, 0), -8.0, randf_range(0.9, 1.05))
		return
	birds += 1
	_show()


func _show() -> void:
	_meat.visible = fed and birds < MOST
	for i: int in MOST:
		_ravens[i].visible = i < birds
	_handle.prompt = "Shoo the ravens" if birds > 0 else "Put out meat for the eagles" if not fed else "Wait for the eagles"
	set_process(fed or birds > 0)
