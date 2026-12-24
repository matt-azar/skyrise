extends Prop
## A rail of protective suits. Any of them can be worn: the hood's window frames
## the view and the wearer hears themselves breathe. Q takes it off.

const TAGS: Array[String] = ["VAIL", "HALASZ", "OKAFOR", "ROURKE", "GUEST, 4 ARMS"]
const APART := 0.5
const RAIL := 1.92

var worn := -1

var _suits: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _hood: Hood


func _ready() -> void:
	var plain := _make_suit(2)
	var strange := _make_suit(4)
	for i: int in TAGS.size():
		var suit := pivot(Vector3((i - (TAGS.size() - 1) / 2.0) * APART, RAIL, 0.0))
		suit.rotation.y = [0.35, 0.22, 0.4, 0.28, 0.0][i]
		part(strange if i == TAGS.size() - 1 else plain, Vector3.ZERO, suit)
		_suits.append(suit)
		words(TAGS[i], 0.03, Vector3(suit.position.x, 2.0025, 0.1975), LabFrontKit.INK, "sign").visibility_range_end = 9.0
		_handles.append(handle("Put on this suit", Vector3(0.44, 1.5, 0.3), Vector3(suit.position.x, 1.15, 0.05), func(player: Player) -> void:
			if worn == i:
				take_off()
			else:
				wear(i, player)))


func _exit_tree() -> void:
	if _hood != null and is_instance_valid(_hood):
		_hood.queue_free()
		_hood = null


func wear(i: int, player: Player) -> void:
	take_off(true)
	worn = i
	_suits[i].hide()
	_handles[i].prompt = "Hang the suit up"
	sound("lab_front_zip", Vector3(0, 1.4, 0.3), -6.0)
	_hood = Hood.new()
	_hood.off.connect(take_off)
	player.camera.add_child(_hood)
	Captions.say(self, "It fits." if i < TAGS.size() - 1 else "It fits. Two sleeves are left over.")


func take_off(quietly := false) -> void:
	if worn < 0:
		return
	_suits[worn].show()
	_handles[worn].prompt = "Put on this suit"
	worn = -1
	if _hood != null:
		_hood.finish()
		_hood = null
	if not quietly:
		Sounds.play(LabFrontKit.player(self), "lab_front_zip", Vector3(0, 1.4, 0), -8.0, 0.85)


## Hanging from its collar at the origin, facing +Z.
func _make_suit(arms: int) -> ArrayMesh:
	var cloth := "#cbbf9d r0.85"
	var dark := "#1f1f20 r0.75"
	var made: Array = []
	var stretch := Vector2(1.0, 0.62)
	made.append([Shapes.lathe(PackedVector2Array([Vector2(0.15, -0.72), Vector2(0.17, -0.6), Vector2(0.165, -0.4), Vector2(0.19, -0.2), Vector2(0.17, -0.09), Vector2(0.09, -0.03), Vector2(0.075, 0.0)]), Blocks.material(cloth), 16, stretch), Transform3D.IDENTITY])
	made.append([Shapes.lathe(PackedVector2Array([Vector2(0.1, -0.03), Vector2(0.125, 0.0), Vector2(0.115, 0.03), Vector2(0.0, 0.05)]), Blocks.material(cloth), 14, Vector2(1.0, 0.8)), Transform3D.IDENTITY])
	# The hood hangs forward, empty.
	made.append([Shapes.lathe(PackedVector2Array([Vector2(0, -0.15), Vector2(0.08, -0.14), Vector2(0.125, -0.05), Vector2(0.12, 0.05), Vector2(0.07, 0.12), Vector2(0, 0.14)]), Blocks.material(cloth), 16, Vector2(1.0, 0.7)), LabFrontKit.at(0, -0.1, 0.13, Vector3(0.5, 0, 0))])
	made.append([Blocks.rounded_mesh(Vector3(0.17, 0.11, 0.02), 0.009, dark), LabFrontKit.at(0, -0.11, 0.212, Vector3(0.5, 0, 0))])
	made.append([Blocks.rounded_mesh(Vector3(0.145, 0.085, 0.012), 0.005, "#7f8a88 r0.1 m0.5"), LabFrontKit.at(0, -0.109, 0.219, Vector3(0.5, 0, 0))])
	for side: float in [-1.0, 1.0]:
		made.append([Shapes.tube(PackedVector3Array([Vector3(side * 0.08, -0.68, 0), Vector3(side * 0.09, -0.95, 0.01), Vector3(side * 0.095, -1.3, 0)]), 0.076, Blocks.material(cloth), 10), Transform3D.IDENTITY])
		made.append([Blocks.rounded_mesh(Vector3(0.1, 0.13, 0.19), 0.03, dark), LabFrontKit.at(side * 0.097, -1.33, 0.035)])
	for i: int in arms:
		var side := -1.0 if i % 2 == 0 else 1.0
		var low := (i / 2) * 0.2
		made.append([Shapes.tube(PackedVector3Array([Vector3(side * 0.13, -0.13 - low, 0), Vector3(side * 0.21, -0.32 - low, 0.01), Vector3(side * 0.225, -0.62 - low, 0.03)]), 0.05, Blocks.material(cloth), 9), Transform3D.IDENTITY])
		made.append([Blocks.rounded_mesh(Vector3(0.06, 0.15, 0.09), 0.025, dark), LabFrontKit.at(side * 0.226, -0.69 - low, 0.035)])
	made.append([Blocks.box_mesh(Vector3(0.012, 0.5, 0.004), "#b9bcbd r0.3 m0.9"), LabFrontKit.at(0, -0.42, 0.112)])
	made.append([Blocks.box_mesh(Vector3(0.08, 0.08, 0.004), "#e0b01c r0.6"), LabFrontKit.at(0.08, -0.26, 0.113, Vector3(0, 0.25, 0))])
	made.append([Shapes.tube(PackedVector3Array([Vector3(0, 0.03, 0), Vector3(0, 0.0, -0.03), Vector3(0, 0.05, -0.035), Vector3(0, 0.075, 0)]), 0.004, Blocks.material("#7f8486 r0.4 m0.8"), 6), Transform3D.IDENTITY])
	return LabFrontKit.join(made)


## The inside of a hood, seen by whoever wears it.
class Hood extends Node3D:
	signal off

	const FAR := 0.13 # In front of the eyes.
	const WINDOW := Vector2(0.17, 0.088)

	var _breath: AudioStreamPlayer
	var _since := 0.0

	func _ready() -> void:
		name = "Hood"
		var points := PackedVector3Array()
		var normals := PackedVector3Array()
		var steps := 48
		for ring: int in 2: # A rubber rim, then the dark of the hood.
			for i: int in steps:
				var corners: Array[Vector3] = []
				for j: int in 2:
					var angle := TAU * (i + j) / steps
					var way := Vector2(signf(cos(angle)) * pow(absf(cos(angle)), 0.45), signf(sin(angle)) * pow(absf(sin(angle)), 0.45))
					var near: Vector2 = way * WINDOW * [1.0, 1.07][ring]
					var far: Vector2 = way * WINDOW * [1.07, 4.5][ring]
					corners.append(Vector3(near.x, near.y, [-FAR - 0.012, -FAR][ring]))
					corners.append(Vector3(far.x, far.y, [-FAR, -FAR + 0.02][ring]))
				for corner: int in [0, 2, 1, 1, 2, 3]:
					points.append(corners[corner])
					normals.append(Vector3.BACK)
		var surface := []
		surface.resize(Mesh.ARRAY_MAX)
		surface[Mesh.ARRAY_VERTEX] = points
		surface[Mesh.ARRAY_NORMAL] = normals
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("1b1b1a")
		material.roughness = 0.9
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.surface_set_material(0, material)
		var rim := MeshInstance3D.new()
		rim.mesh = mesh
		rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rim.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		add_child(rim)
		_breath = AudioStreamPlayer.new()
		_breath.stream = Sounds.stream("loop_lab_front_breath")
		_breath.volume_db = -17.0
		add_child(_breath)
		_breath.play()

	func finish() -> void:
		if _hands_free():
			Captions.carry(self, "")
		queue_free()

	func _hands_free() -> bool:
		return is_inside_tree() and Hands.carried(self) == null

	func _process(delta: float) -> void:
		var player := LabFrontKit.player(self)
		visible = player != null and player.station == null
		_since -= delta
		if _since <= 0.0:
			_since = 0.4
			if _hands_free():
				Captions.carry(self, "Protective suit     [Q]  Take off")

	func _unhandled_input(event: InputEvent) -> void:
		var player := LabFrontKit.player(self)
		if event.is_action_pressed(&"extra") and player != null and player.station == null and _hands_free():
			get_viewport().set_input_as_handled()
			off.emit()
