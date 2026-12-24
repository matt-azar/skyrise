class_name MobyWorksSwab
extends Prop
## A swab in its bucket. Take it, and F washes the planks underfoot. They dry in a while.

const MOST := 10
const WET := 40.0

var there := true
var strokes := 0

var _look: MeshInstance3D
var _handle: Interactable
var _patches: Array[MeshInstance3D] = []


func _ready() -> void:
	_look = part(mesh(), Vector3(0.03, 0.12, 0.0))
	_look.rotation = Vector3(-0.12, 0.4, 0.13)
	_handle = handle("", Vector3(0.36, 1.5, 0.36), Vector3(0.03, 0.75, 0), _on_used)
	_show()


## Upright, on its strands.
static func mesh() -> ArrayMesh:
	var mold := MobyWorksMold.new()
	mold.rod(0.014, 1.3, Vector3(0, 0.75, 0), MobyWorksThings.ASH, Vector3.ZERO, 8)
	mold.rod(0.028, 0.05, Vector3(0, 0.15, 0), MobyWorksThings.HEMP, Vector3.ZERO, 8)
	for i: int in 16:
		var angle := i * 2.4
		var out := 0.05 + 0.05 * ((i * 7) % 5) / 5.0
		var way := Vector3(sin(angle), 0, cos(angle))
		mold.tube([Vector3(0, 0.15, 0) + way * 0.015, way * out * 0.7 + Vector3(0, 0.1, 0), way * out + Vector3(0, 0.02, 0), way * (out + 0.03) + Vector3(0, 0.008, 0)], 0.009, "#8b8472 r1" if i % 3 else "#746d5c r1", 5)
	return mold.mesh()


func _on_used(player: Player) -> void:
	var hands := Hands.of(player)
	if there:
		there = false
		var held := Held.new(&"swab", "Swab", Vector3(0.12, 0.12, 1.35))
		held.pose = Transform3D(Basis.from_euler(Vector3(deg_to_rad(-52), 0.25, 0)), Vector3(0.2, -0.35, -0.75))
		held.mass = 1.0
		var look := MeshInstance3D.new()
		look.mesh = mesh()
		look.rotation.x = PI / 2.0
		look.position = Vector3(0, 0.05, -0.7)
		held.add_child(look)
		held.verb = "Swab the deck"
		held.on_use = func(by: Player) -> void: swab(by, held, look)
		hands.take(held)
		sound("moby_works_dip", Vector3(0, 0.3, 0), -4.0)
	elif Hands.has(self, "swab"):
		there = true
		hands.discard()
		sound("moby_works_dip", Vector3(0, 0.3, 0), -6.0, 0.9)
	else:
		sound("moby_works_dip", Vector3(0, 0.3, 0), -6.0)
	_show()


func swab(player: Player, held: Held, look: Node3D) -> void:
	if held.data.get("busy", false):
		return
	held.data["busy"] = true
	Sounds.play(held, "moby_works_swab", Vector3(0, 0, -0.7), -3.0, randf_range(0.93, 1.05))
	var rub := held.create_tween()
	rub.tween_property(look, "position:x", 0.16, 0.25).set_trans(Tween.TRANS_SINE)
	rub.tween_property(look, "position:x", -0.16, 0.4).set_trans(Tween.TRANS_SINE)
	rub.tween_property(look, "position:x", 0.0, 0.25).set_trans(Tween.TRANS_SINE)
	rub.tween_callback(func() -> void: held.data["busy"] = false)
	var from := player.camera.global_position
	var ahead := -player.camera.global_basis.z
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3(ahead.x, -1.6, ahead.z).normalized() * 2.6, 1, [player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or (hit.normal as Vector3).y < 0.9:
		return
	strokes += 1
	_wet(hit.position)
	if strokes == 5:
		Captions.say(self, "“...the decks never look so white as just after what they call an affair of oil.”")


func _wet(at: Vector3) -> void:
	var patch: MeshInstance3D
	if _patches.size() < MOST:
		var sheet := QuadMesh.new()
		sheet.size = Vector2(0.95, 0.6)
		sheet.orientation = PlaneMesh.FACE_Y
		var look := ShaderMaterial.new()
		look.shader = load("res://game/props/moby/works_wet.gdshader") as Shader
		look.set_shader_parameter(&"seed", _patches.size() * 3.7)
		sheet.material = look
		patch = part(sheet, Vector3.ZERO)
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		patch = _patches.pop_front()
	_patches.append(patch)
	patch.global_position = at + Vector3.UP * 0.004
	patch.rotation.y = randf_range(-0.5, 0.5)
	patch.show()
	var look := (patch.mesh as QuadMesh).material as ShaderMaterial
	if patch.has_meta(&"drying"):
		(patch.get_meta(&"drying") as Tween).kill()
	look.set_shader_parameter(&"wet", 1.0)
	var drying := create_tween()
	drying.tween_interval(WET * 0.4)
	drying.tween_property(look, "shader_parameter/wet", 0.0, WET * 0.6)
	drying.tween_callback(patch.hide)
	patch.set_meta(&"drying", drying)


func _show() -> void:
	_look.visible = there
	_handle.prompt = "Take the swab" if there else "Put the swab back"
