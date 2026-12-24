class_name RomeCaesarRobe
extends Prop
## Caesar's robe for the Senate, on its stand. Dressing takes three moves, as it always did.
## Whoever wears it can look down and see it.

const STEPS: Array[String] = ["Lift the robe", "Throw it over your left shoulder", "Take up the folds"]
const SAID: Array[String] = ["", "Eighteen feet of wool. It used to take a slave.", "You look like a man with an appointment."]

## How far dressing has come: 3 is dressed.
var step := 0

var _robe: Node3D
var _handle: Interactable
var _voice: Voice
var _worn: Node3D


func _ready() -> void:
	_robe = pivot(Vector3(0, 0.12, 0))
	_wool(_robe, 1.0)
	_handle = handle(STEPS[0], Vector3(0.72, 1.6, 0.42), Vector3(0, 0.85, 0.02), func(player: Player) -> void: dress(player))
	_voice = Voice.add_to(self, Vector3(0, 1.6, 0.3))
	remember()
	_show()


func dress(player: Player) -> void:
	if step >= 3:
		step = 0
		sound("rome_caesar_cloth", Vector3(0, 1.2, 0), -6.0, 0.9)
		_show()
		return
	step += 1
	sound("rome_caesar_cloth", Vector3(0, 1.2, 0), -4.0, 0.9 + step * 0.08)
	if step == 1:
		_voice.speak("rome_caesar/robe")
	elif not SAID[step - 1].is_empty():
		Captions.say(self, SAID[step - 1], 3.0)
	if step == 3:
		fact("rome_robed")
	_show(player)


func is_worn() -> bool:
	return step >= 3


func _show(player: Player = null) -> void:
	_handle.prompt = "Hang the robe up" if step >= 3 else STEPS[step]
	_robe.visible = step < 1
	if _worn != null:
		_worn.queue_free()
		_worn = null
	if step < 1:
		return
	if player == null:
		player = get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	_worn = Node3D.new()
	_worn.name = "CaesarRobe"
	player.add_child(_worn)
	if step >= 2:
		_sash(_worn)
	if step >= 3:
		_wool(_worn, 1.2)
	_follow()
	set_process(true)


func _process(_delta: float) -> void:
	if _worn == null:
		set_process(false)
		return
	_follow()


func _follow() -> void:
	var player := _worn.get_parent() as Player
	_worn.rotation.y = player.yaw + PI - player.rotation.y
	# It stays behind the eyes, so that it is seen by looking down and never in the way.
	_worn.position = Basis(Vector3.UP, player.yaw - player.rotation.y) * Vector3(0, 0, 0.16)
	_worn.visible = player.seat == null and player.station == null and player.camera.global_position.y > player.global_position.y + 1.5


## A long robe with a purple edge: folds round an oval that widens toward the hem.
func _wool(to: Node3D, wide: float) -> void:
	for band: Array in [[0.0, 0.055, "4a1536"], [0.055, 1.0, "e8e0cd"]]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var round_ := 72
		var up := 12 if band[1] > 0.5 else 1
		for y: int in up + 1:
			var v := lerpf(band[0], band[1], float(y) / up)
			for i: int in round_ + 1:
				var a := TAU * i / round_
				var fold := sin(a * 13.0 + v * 1.3) * lerpf(0.035, 0.008, v) + sin(a * 5.0 - v * 2.5) * 0.012
				var r := Vector2(lerpf(0.31, 0.225, v), lerpf(0.24, 0.12, v)) * (wide if v < 0.98 else wide * 0.8)
				var shade := 0.72 + fold * 7.0
				tool.set_color(Color(shade, shade, shade))
				tool.add_vertex(Vector3(cos(a) * (r.x + fold), v * 1.38 - 0.03 * absf(cos(a)) * v, sin(a) * (r.y + fold)))
		for y: int in up:
			for i: int in round_:
				var at := y * (round_ + 1) + i
				for corner: int in [0, round_ + 1, 1, 1, round_ + 1, round_ + 2]:
					tool.add_index(at + corner)
		tool.generate_normals()
		var wool := RomeCaesarHouse.painted("cloth")
		wool.set_shader_parameter(&"dye", Color(String(band[2])))
		var made := part(tool.commit(), Vector3.ZERO, to)
		made.material_override = wool
	_sash(to)


## The fold thrown over the left shoulder, with its purple stripe.
func _sash(to: Node3D) -> void:
	for strip: Array in [[0.0, 0.035, "e2d9c4"], [0.042, 0.014, "4a1536"]]:
		var path := PackedVector3Array()
		for i: int in 19:
			var t := i / 18.0
			var a := lerpf(-0.6, PI + 0.5, t)
			path.append(Vector3(cos(a) * 0.27, 0.72 + 0.62 * pow(t, 0.8) + float(strip[0]) * 0.6, 0.02 + sin(a) * (0.19 + float(strip[0]) * 0.3)))
		var made := part(Shapes.tube(path, strip[1], Blocks.material("#%s r0.9" % strip[2]), 8), Vector3.ZERO, to)
		made.name = "Sash"


func capture() -> Dictionary:
	return {"step": step}


func restore(state: Dictionary) -> void:
	step = clampi(int(state.get("step", 0)), 0, 3)
	_show()


func _exit_tree() -> void:
	if is_instance_valid(_worn):
		_worn.queue_free()
		_worn = null
