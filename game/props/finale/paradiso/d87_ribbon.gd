extends Prop
## A vow: a white ribbon tied to the laurel. Untied, it goes up by itself, and hangs from then on
## in the air above, before the first of the veiled women.

const SILK := preload("res://game/props/finale/paradiso/d87_ribbon.gdshader")
const SECONDS := 15.0

var untied := false
var above := D87Scene.shell(deg_to_rad(-45.5), 28.0).lerp(Vector3(0, 28.0, D87Scene.axis(28.0)), 0.045) ## Beside her, over everybody's head.
var tied := Vector3.ZERO ## On the bough, from data/finale/d87.json.

var _ribbon: MeshInstance3D
var _knot: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var tie: Array = Building.read_json(D87Scene.PLACES).tie
	tied = Vector3(tie[0], tie[1], tie[2])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 44
	for i: int in steps:
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)] as Array[Vector2i]:
			tool.set_uv(Vector2(corner.x, (i + corner.y) / float(steps)))
			tool.set_normal(Vector3.BACK)
			tool.add_vertex(Vector3((corner.x - 0.5) * 0.055, 0, 0))
	_ribbon = part(tool.commit(), tied)
	var silk := ShaderMaterial.new()
	silk.shader = SILK
	_ribbon.material_override = silk
	_ribbon.custom_aabb = AABB(Vector3(-0.6, -0.2, -0.6), Vector3(1.2, 2.2, 1.2))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.035
	ring.outer_radius = 0.055
	ring.rings = 20
	ring.ring_segments = 8
	_knot = part(ring, tied)
	_knot.material_override = FinaleFigures.stone(Color("#e9e6de"), 0.6, 0.0, 0.0)
	_handle = handle("Untie the ribbon", Vector3(0.45, 1.0, 0.45), tied + Vector3.UP * 0.4, func(_player: Player) -> void: untie())


func untie() -> void:
	if untied:
		return
	untied = true
	_put_off()
	sound("d87_bead", tied, -12.0, 0.5)
	var way := Curve3D.new()
	var points: Array[Vector3] = [tied, Vector3(-2.2, 4.5, 6.5), Vector3(0.5, 10, 14.5), Vector3(2.5, 17, 20), Vector3(-2, 25, 23), Vector3(-6, 28.6, 29), above]
	for i: int in points.size():
		var along := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
		way.add_point(points[i], -along, along)
	var go := func(share: float) -> void: _ribbon.position = way.sample_baked(share * way.get_baked_length(), true)
	create_tween().tween_method(go, 0.0, 1.0, SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func capture() -> Dictionary:
	return {"untied": untied}


func restore(state: Dictionary) -> void:
	untied = state.get("untied", false)
	if untied:
		_put_off()
		_ribbon.position = above


func _put_off() -> void:
	_handle.enabled = false
	_handle.collision_layer = 0
	_knot.visible = false
