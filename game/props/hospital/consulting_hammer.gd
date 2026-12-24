class_name HospitalConsultingHammer
extends Held
## A reflex hammer. Used on the visitor's own knee, it works.

const REPLIES: Array[String] = ["Your foot has its own opinion.", "Again. It was not a coincidence.", "The knee is awake at four in the morning, and says so.", "", "The other knee pretends not to have noticed."]

var _leg: Node3D
var _knocks := 0


func _init() -> void:
	super(&"hospital_hammer", "Reflex hammer", Vector3(0.08, 0.04, 0.24))
	verb = "Tap your knee"
	on_use = _tap
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape()
	add_child(mesh)
	pose = Transform3D(Basis.from_euler(Vector3(0.35, 0.2, -0.35)), Vector3(0.22, -0.36, -0.5))


## Steel and a rubber wedge, standing on its handle.
static func shape() -> ArrayMesh:
	var made := BowlingAssembly.new()
	made.cylinder(0.006, 0.19, Vector3(0, 0.095, 0), "#b9bcbc r0.28 m0.85", Vector3.ZERO, 12)
	made.cylinder(0.009, 0.06, Vector3(0, 0.03, 0), "#1c1a19 r0.8", Vector3.ZERO, 12)
	made.prism(PackedVector2Array([Vector2(-0.034, 0.0), Vector2(0.034, 0.0), Vector2(0.012, 0.045), Vector2(-0.012, 0.045)]), 0.022, Vector3(0, 0.185, 0), "#7a2a1c r0.75")
	made.cylinder(0.0085, 0.05, Vector3(0, 0.205, 0), "#b9bcbc r0.28 m0.85", Vector3.ZERO, 12)
	return made.build()


func _tap(player: Player) -> void:
	if _leg != null:
		return
	_knocks += 1
	var swing := create_tween()
	swing.tween_property(self, ^"rotation:x", pose.basis.get_euler().x - 0.9, 0.12)
	swing.tween_property(self, ^"rotation:x", pose.basis.get_euler().x, 0.35)
	# A shoe and a shin come up into view by themselves.
	_leg = Node3D.new()
	var mesh := MeshInstance3D.new()
	mesh.mesh = _shin()
	mesh.position = Vector3(0, -0.42, 0)
	_leg.add_child(mesh)
	player.camera.add_child(_leg)
	_leg.position = Vector3(-0.12, -0.62, -0.5)
	_leg.rotation.x = -0.5
	await get_tree().create_timer(0.1, false).timeout
	if not is_instance_valid(_leg) or not is_inside_tree():
		return
	Sounds.play(player, "hospital_consulting_hammer", Vector3(0, 0.5, 0), -4.0)
	var kick := _leg.create_tween()
	kick.tween_property(_leg, ^"rotation:x", 1.45, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	kick.tween_property(_leg, ^"rotation:x", 1.1, 0.18).set_trans(Tween.TRANS_SINE)
	kick.tween_property(_leg, ^"rotation:x", -0.6, 0.6).set_trans(Tween.TRANS_BOUNCE)
	var reply := REPLIES[(_knocks - 1) % REPLIES.size()]
	if not reply.is_empty():
		Captions.say(self, reply)
	await kick.finished
	if is_instance_valid(_leg):
		_leg.queue_free()
	_leg = null


static func _shin() -> ArrayMesh:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(0.052, 0), Vector2(0.058, 0.1), Vector2(0.062, 0.28), Vector2(0.06, 0.4), Vector2(0, 0.41)], Vector3(0, 0.05, 0), "#2b3040 r0.95")
	made.cylinder(0.04, 0.08, Vector3(0, 0.03, 0), "#7a2a1c r0.95", Vector3.ZERO, 14)
	made.rounded(Vector3(0.088, 0.075, 0.27), 0.034, Vector3(0, -0.025, -0.065), "#2a1a12 r0.35")
	made.rounded(Vector3(0.092, 0.018, 0.275), 0.006, Vector3(0, -0.062, -0.065), "#120c08 r0.6")
	return made.build()


func _exit_tree() -> void:
	if is_instance_valid(_leg):
		_leg.queue_free()
	_leg = null
