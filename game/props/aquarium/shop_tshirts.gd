extends Prop
## A rail of shirts to flick through. The front one shows its picture.

const SHIRTS: Array[Array] = [["octopus", "PROSPERA KNOWS", "1c5a54"], ["sunfish", "LOOKS UNFINISHED. IS NOT.", "17324a"], ["anglerfish", "DO NOT FOLLOW THE LIGHT", "26222c"], ["", "I WENT TO THE BOTTOM", "7a3424"]]
const BEHIND := 9

var _front := 0
var _shown: Node3D
var _cloth: MeshInstance3D
var _picture: MeshInstance3D
var _paper: StandardMaterial3D
var _busy := false


func _ready() -> void:
	var rack := ShopMesh.new()
	for i: int in BEHIND:
		var shirt := ShopMesh.new()
		_shirt(shirt, Color(String(SHIRTS[(i + 1) % 4][2])).lightened(0.05 * (i % 3)))
		rack.join(shirt, ShopKit.place(Vector3(-0.46 + i * 0.075, 1.64, 0), Vector3(0, PI / 2.0 + 0.1 * sin(i * 3.0), 0)))
	_shown = pivot(Vector3(0.36, 1.64, 0.02))
	_shown.rotation.y = 0.12
	part(rack.commit(ShopMesh.finish(0.92)), Vector3.ZERO)
	_cloth = part(ArrayMesh.new(), Vector3.ZERO, _shown)
	_paper = ShopPrint.paper(0.06, 0.92)
	_paper.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_picture = ShopKit.sheet(Vector2(0.27, 0.27), _paper)
	_picture.position = Vector3(0, -0.4, 0.056)
	_shown.add_child(_picture)
	handle("Look through the shirts", Vector3(1.2, 0.95, 0.5), Vector3(0, 1.2, 0), _flick)
	_show()


func _shirt(mesh: ShopMesh, color: Color) -> void:
	var brass := Color("c8924a")
	mesh.rod([Vector3(0, -0.075, 0), Vector3(0, -0.02, 0), Vector3(0.018, 0.0, 0), Vector3(0, 0.02, 0), Vector3(-0.012, 0.012, 0)], 0.003, brass, 5)
	var path: Array[Vector3] = [Vector3(0, -0.74, 0), Vector3(0, -0.72, 0), Vector3(0, -0.45, 0), Vector3(0, -0.22, 0), Vector3(0, -0.13, 0), Vector3(0, -0.085, 0)]
	mesh.limb(path, [Vector2(0.2, 0.03), Vector2(0.21, 0.04), Vector2(0.21, 0.042), Vector2(0.21, 0.04), Vector2(0.15, 0.03), Vector2(0.075, 0.018)] as Array[Vector2], color, 16, Vector3.RIGHT)
	for side: float in [-1.0, 1.0]:
		mesh.limb([Vector3(side * 0.12, -0.14, 0), Vector3(side * 0.2, -0.2, 0), Vector3(side * 0.275, -0.32, 0.0)], [Vector2(0.05, 0.028), Vector2(0.075, 0.032), Vector2(0.07, 0.026)] as Array[Vector2], color, 10, Vector3(side * 0.7, 0.7, 0))


func _show() -> void:
	var design := SHIRTS[_front]
	var mesh := ShopMesh.new()
	_shirt(mesh, Color(String(design[2])))
	_cloth.mesh = mesh.commit(ShopMesh.finish(0.92))
	ShopPrint.onto(_paper, ShopPrint.page(Vector2(384, 384), Color(Color("efe8d2"), 0.0), func(on: Control) -> void:
		var ink := Color("efe0b8")
		if String(design[0]).is_empty():
			for i: int in 9: # A line going down, and down.
				on.draw_line(Vector2(192 - 80 + i * 8, 20 + i * 24), Vector2(192 + 80 - i * 8, 20 + i * 24), ink, 5.0)
		else:
			SeaPictures.draw(on, design[0], Rect2(52, 0, 280, 270), ink)
		ShopPrint.write(on, design[1], Vector2(192, 280), 36, ink, "bold", true, 380)), self)


func _flick(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	sound("page", Vector3(0.3, 1.4, 0), -12.0, 0.7)
	var away := create_tween().set_trans(Tween.TRANS_SINE)
	away.tween_property(_shown, "position:x", 0.56, 0.22)
	away.parallel().tween_property(_shown, "rotation:y", 1.4, 0.22)
	await away.finished
	_front = (_front + 1) % SHIRTS.size()
	_show()
	var back := create_tween().set_trans(Tween.TRANS_SINE)
	back.tween_property(_shown, "position:x", 0.36, 0.3)
	back.parallel().tween_property(_shown, "rotation:y", 0.12, 0.3)
	await back.finished
	_busy = false
