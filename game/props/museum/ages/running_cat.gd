extends Prop
## A cat drawn in brass wire, short of five real bones. When the last one is
## back it runs.

const RUN_SECONDS := 7.0
const STRIDE := 1.9 # Strides each second.
const WIRE := 0.007
const HIP := Vector3(0.44, 1.62, 0.1)
const SHOULDER := Vector3(-0.42, 1.58, 0.1)

## Joints: parent, place from the parent, turn at rest in degrees, swing, and
## how far through the stride it swings.
const JOINTS: Dictionary[String, Array] = {
	"hip_right": ["", HIP, -38.0, 0.6, 0.0],
	"knee_right": ["hip_right", Vector3(0, -0.33, 0), 78.0, 0.5, -1.2],
	"hock_right": ["knee_right", Vector3(0, -0.3, 0), -62.0, 0.3, -2.0],
	"hip_left": ["", HIP - Vector3(0, 0, 0.07), 34.0, 0.6, 0.7],
	"knee_left": ["hip_left", Vector3(0, -0.33, 0), 30.0, 0.5, -0.5],
	"hock_left": ["knee_left", Vector3(0, -0.3, 0), -30.0, 0.3, -1.3],
	"shoulder_right": ["", SHOULDER, 28.0, 0.55, 2.4],
	"elbow_right": ["shoulder_right", Vector3(0.0, -0.27, 0), -72.0, 0.5, 1.2],
	"wrist_right": ["elbow_right", Vector3(0, -0.29, 0), 40.0, 0.3, 0.4],
	"shoulder_left": ["", SHOULDER - Vector3(0, 0, 0.07), -30.0, 0.55, 3.1],
	"elbow_left": ["shoulder_left", Vector3(0, -0.27, 0), -25.0, 0.5, 1.9],
	"wrist_left": ["elbow_left", Vector3(0, -0.29, 0), 15.0, 0.3, 1.1],
}
## Bone: its joint, and where its middle sits from there.
const PLACES: Dictionary[String, Array] = {
	"pelvis": ["", Vector3(0.44, 1.66, 0.06)],
	"femur_right": ["hip_right", Vector3(0, -0.16, 0.0)],
	"femur_left": ["hip_left", Vector3(0, -0.16, 0.0)],
	"humerus": ["shoulder_right", Vector3(0, -0.13, 0.0)],
	"ulna": ["elbow_right", Vector3(0, -0.12, 0.0)],
}

var placed: Array[String] = []

var _joints: Dictionary[String, Node3D] = {}
var _bones: Dictionary[String, Node3D] = {}
var _gaps: Dictionary[String, Node3D] = {}
var _cradles: Dictionary[String, Interactable] = {}
var _light: OmniLight3D
var _again: Interactable
var _ran := 0.0


func _ready() -> void:
	remember()
	set_process(false)
	_draw_body()
	await FloorManager.breathe(self)
	for id: String in JOINTS:
		var joint: Array = JOINTS[id]
		_joints[id] = pivot(joint[1], self if String(joint[0]).is_empty() else _joints[joint[0]])
		_joints[id].rotation.z = deg_to_rad(joint[2])
		ball(0.013, Vector3.ZERO, "museum_brass", _joints[id])
		await FloorManager.breathe(self)
	for side: String in ["right", "left"]:
		_wire([Vector3.ZERO, Vector3(0.03, -0.1, 0), Vector3(0, -0.3, 0)], _joints["knee_" + side])
		_wire([Vector3.ZERO, Vector3(0, -0.13, 0), Vector3(-0.03, -0.15, 0), Vector3(-0.09, -0.155, 0)], _joints["hock_" + side])
		_wire([Vector3.ZERO, Vector3(0, -0.05, 0), Vector3(-0.03, -0.07, 0), Vector3(-0.08, -0.075, 0)], _joints["wrist_" + side])
	_wire([Vector3.ZERO, Vector3(0.015, -0.13, 0), Vector3(0, -0.27, 0)], _joints["shoulder_left"])
	_wire([Vector3.ZERO, Vector3(-0.01, -0.14, 0), Vector3(0, -0.29, 0)], _joints["elbow_left"])
	for bone: String in PLACES:
		var place: Array = PLACES[bone]
		var home: Node3D = self if String(place[0]).is_empty() else _joints[place[0]]
		var model := CatBones.model(bone)
		model.position = place[1]
		home.add_child(model)
		Blocks.light_from_probes(model)
		model.visible = false
		_bones[bone] = model
		# What is missing shows as a flat dark shape.
		var gap := CatBones.model(bone)
		gap.position = place[1]
		gap.scale.z = 0.05
		home.add_child(gap)
		for mesh: Node in gap.find_children("*", "MeshInstance3D", true, false):
			(mesh as MeshInstance3D).material_override = Blocks.material("#0b110f r1")
			(mesh as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		_gaps[bone] = gap
		var at := _from_joint(home, place[1])
		_cradles[bone] = handle("Empty cradle: " + CatBones.BONES[bone].to_lower(), Vector3(0.2, 0.2, 0.1),
				Vector3(at.x, at.y, 0.14 if bone != "femur_left" else 0.1), _offer.bind(bone))
		await FloorManager.breathe(self)
	_light = lamp(Vector3(0, 1.9, 0.8), Color(1.0, 0.86, 0.62), 0.0, 2.8)
	_light.visible = false
	_again = handle("Let it run", Vector3(1.7, 1.0, 0.06), Vector3(0, 1.4, 0.16), func(_player: Player) -> void: run())
	_again.enabled = false


## A point in one of the cat's joints, from the prop's origin.
func _from_joint(joint: Node3D, at: Vector3) -> Vector3:
	while joint != self:
		at = joint.transform * at
		joint = joint.get_parent() as Node3D
	return at


func capture() -> Dictionary:
	return {"placed": placed}


func restore(state: Dictionary) -> void:
	for bone: Variant in state.get("placed", []):
		if String(bone) in PLACES and not String(bone) in placed:
			_place(String(bone))
	if is_whole():
		_light_up(0.0)


func is_whole() -> bool:
	return placed.size() == PLACES.size()


## Puts a bone in a cradle. Returns false if it does not belong there.
func put(bone: String, cradle: String) -> bool:
	if bone != cradle or bone in placed:
		return false
	_place(bone)
	get_tree().call_group(&"museum_lost_bones", &"give_back", bone)
	fact("museum/bone_" + bone)
	return true


func run() -> void:
	if not is_whole() or is_processing():
		return
	_ran = 0.0
	set_process(true)
	sound("museum_ages_gallop", Vector3(0, 1.0, 0.2), -2.0)


func _process(delta: float) -> void:
	_ran += delta
	var done := minf(_ran / RUN_SECONDS, 1.0)
	var effort := smoothstep(0.02, 0.14, done) * (1.0 - smoothstep(0.82, 1.0, done))
	for id: String in JOINTS:
		var joint: Array = JOINTS[id]
		var swing := sin(_ran * STRIDE * TAU + float(joint[4])) * float(joint[3])
		_joints[id].rotation.z = deg_to_rad(joint[2]) + swing * effort
	if done >= 1.0:
		set_process(false)


func _offer(player: Player, cradle: String) -> void:
	var held := Hands.of(player).item
	if held == null or not String(held.id).begins_with("cat_bone:"):
		Captions.say(self, "A cradle for the %s. Empty." % CatBones.BONES[cradle].to_lower())
		return
	var bone := String(held.id).get_slice(":", 1)
	if not put(bone, cradle):
		Captions.say(self, "The %s does not fit this cradle." % CatBones.BONES[bone].to_lower())
		return
	Hands.of(player).discard()
	sound("museum_ages_bone", _cradles[bone].position, -2.0)
	var left := PLACES.size() - placed.size()
	if left > 0:
		Captions.say(self, "The bone fits. %d left to find." % left)
		return
	sound("museum_ages_whole", Vector3(0, 1.4, 0.2))
	_light_up(1.2)
	create_tween().tween_callback(run).set_delay(1.6)


func _place(bone: String) -> void:
	placed.append(bone)
	_bones[bone].visible = true
	_gaps[bone].visible = false
	_cradles[bone].enabled = false
	_again.enabled = is_whole()


func _light_up(seconds: float) -> void:
	_light.visible = true
	if seconds <= 0.0:
		_light.light_energy = 1.6
		return
	create_tween().tween_property(_light, "light_energy", 1.6, seconds)


## Back, belly, neck, head and tail, all in one mesh.
func _draw_body() -> void:
	var lines: Array[Array] = [
		[HIP, Vector3(0.25, 1.7, 0.06), Vector3(0.0, 1.7, 0.06), Vector3(-0.25, 1.66, 0.06), Vector3(-0.45, 1.68, 0.06),
				Vector3(-0.6, 1.76, 0.06), Vector3(-0.7, 1.82, 0.06)],
		[HIP, Vector3(0.6, 1.62, 0.06), Vector3(0.75, 1.55, 0.06), Vector3(0.88, 1.56, 0.06), Vector3(0.95, 1.63, 0.06)],
		[Vector3(-0.68, 1.82, 0.06), Vector3(-0.7, 1.89, 0.06), Vector3(-0.76, 1.9, 0.06), Vector3(-0.84, 1.86, 0.06),
				Vector3(-0.92, 1.81, 0.06), Vector3(-0.92, 1.77, 0.06), Vector3(-0.8, 1.75, 0.06), Vector3(-0.68, 1.82, 0.06)],
		[Vector3(-0.71, 1.89, 0.06), Vector3(-0.69, 1.94, 0.06), Vector3(-0.75, 1.9, 0.06)],
		[Vector3(-0.45, 1.44, 0.06), Vector3(-0.3, 1.37, 0.06), Vector3(-0.1, 1.38, 0.06), Vector3(0.1, 1.45, 0.06), Vector3(0.3, 1.55, 0.06)],
	]
	for i: int in 8:
		var x := -0.4 + i * 0.075
		lines.append([Vector3(x, 1.685, 0.06), Vector3(x - 0.02, 1.55, 0.09), Vector3(x + 0.02, 1.4 + absf(i - 2) * 0.008, 0.06)])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("museum_brass"))
	for line: Array in lines:
		tool.append_from(Shapes.loose(Shapes.tube(PackedVector3Array(line), WIRE, null, 7)), 0, Transform3D.IDENTITY)
	part(tool.commit(), Vector3.ZERO)


func _wire(line: Array[Vector3], joint: Node3D) -> void:
	tube(line, WIRE, "museum_brass", joint)
