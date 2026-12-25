class_name HauntedFrontRaven
extends HauntedProp
## A stuffed raven that was taught one word, for use on builders. The origin is
## under its perch. Its body is data; the head turns.

const BIRD := "res://art/models/raven_scan/raven_scan.gltf"
const LIFT := Vector3(0, 0.055, 0) ## How high the branch stands, as in front_hall.py.

var _head: Node3D
var _voice: Voice
var _busy := false


func _ready() -> void:
	# The head turns about its neck, which leans forward.
	var bird := (load(BIRD) as PackedScene).instantiate()
	var head := bird.get_node(^"Head") as Node3D
	var neck := pivot(head.position + LIFT)
	neck.basis = head.basis
	_head = pivot(Vector3.ZERO, neck)
	bird.remove_child(head)
	bird.free()
	head.owner = null
	head.transform = Transform3D.IDENTITY
	_head.add_child(head)
	Blocks.light_from_probes(head)
	_voice = Voice.add_to(self, neck.position, -1.0)
	handle("Ask the raven", Vector3(0.24, 0.5, 0.36), Vector3(0, 0.34, 0), ask)
	set_process(false)


func ask(by: Player = null) -> void:
	if _busy:
		return
	_busy = true
	if by != null:
		var away := to_local(by.global_position)
		_face(clampf(atan2(away.x, away.z), -1.4, 1.4), 0.12)
	await get_tree().create_timer(0.8).timeout
	var house := HauntedHouse.of(self)
	_voice.speak("haunted_front/raven_yes" if house != null and house.is_at_peace() else "haunted_front/raven_no")
	var tween := create_tween()
	tween.tween_property(_head, ^"rotation:x", -0.3, 0.12)
	tween.tween_property(_head, ^"rotation:x", 0.0, 0.3)
	_busy = false


func _face(turn: float, seconds: float) -> void:
	create_tween().tween_property(_head, ^"rotation:y", turn, seconds)
