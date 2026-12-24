extends "res://game/props/mall/video/shop.gd"
## A life-size cardboard star of a film. Push it and it wobbles.

@export var star := "snail"
@export var look := "acid"
@export var words_on := "NIGHT OF THE\nPATIENT SNAIL"
@export var under := "Coming to this shelf. Give it time."

var _board: Node3D
var _tween: Tween


func _ready() -> void:
	_board = pivot(Vector3.ZERO)
	var sheet := canvas(Vector2i(512, 768), Vector2(1.1, 1.65), Vector3(0, 0.83, 0.012), _paint, 0.14, _board)
	sheet.transparent_bg = true
	var front := _board.get_node(^"Sheet") as MeshInstance3D
	var ink := (front.mesh as QuadMesh).material as StandardMaterial3D
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	ink.alpha_scissor_threshold = 0.5
	var back := front.duplicate() as MeshInstance3D # Plain card behind.
	var plain := ink.duplicate() as StandardMaterial3D
	plain.emission_enabled = false
	plain.albedo_color = Color(0.3, 0.22, 0.16)
	back.mesh = front.mesh.duplicate() as Mesh
	(back.mesh as QuadMesh).material = plain
	plain.cull_mode = BaseMaterial3D.CULL_FRONT
	back.position.z = 0.006
	_board.add_child(back)
	boxes([[Vector3(0.5, 0.03, 0.4), Vector3(0, 0.015, -0.1), "#8a6a48 r0.9"], [Vector3(0.05, 1.0, 0.012), Vector3(0, 0.5, -0.12), "#8a6a48 r0.9", Basis(Vector3.RIGHT, 0.22)]])
	handle("Push", Vector3(0.9, 1.4, 0.2), Vector3(0, 0.85, 0), func(_player: Player) -> void:
		sound("mall_v_cardboard", Vector3(0, 1, 0), -6.0)
		if _tween != null:
			_tween.kill()
		_tween = create_tween().set_trans(Tween.TRANS_SINE)
		for i: int in 7:
			_tween.tween_property(_board, "rotation:x", (0.22 if i % 2 else -0.22) * pow(0.62, i), 0.22 + i * 0.03)
		_tween.tween_property(_board, "rotation:x", 0.0, 0.3))


func _paint(on: CanvasItem) -> void:
	var p := Art.look(look)
	Art.star(on, star, Vector2(240, 290), 215, p, 0.6)
	Art._slab(on, Vector2.ZERO, 1.0, 40, 470, 432, 210, p[3], 30)
	Art._slab(on, Vector2.ZERO, 1.0, 50, 480, 412, 190, p[0], 24)
	var lines := words_on.split("\n")
	for i: int in lines.size():
		Art.write(on, lines[i], "serif_bold", 62, Vector2(256, 535 + i * 56), p[4], 380)
	Art.write(on, under, "sign_light", 24, Vector2(256, 640), Color("f8efdc"), 380)
	on.draw_rect(Rect2(150, 676, 212, 92), p[3])
