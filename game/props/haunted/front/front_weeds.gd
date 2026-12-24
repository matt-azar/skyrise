class_name HauntedFrontWeeds
extends Prop
## A widow's bonnet and veil on its peg. Worn, it darkens the world to lace,
## and mirrors show it. The origin is where the brim rests.

const WORN := ^"HauntedWeeds"

var _bonnet: Node3D
var _use: Interactable
var _veil: CanvasLayer


static func build(parent: Node3D) -> void:
	var cloth := Blocks.material("haunted_velvet_black")
	Blocks.add_mesh(parent, "Crown", HauntedShapes.lathe(PackedVector2Array([Vector2(0.15, 0.0), Vector2(0.115, 0.02), Vector2(0.1, 0.05), Vector2(0.085, 0.1), Vector2(0.05, 0.125), Vector2(0, 0.13)]), cloth), Vector3.ZERO)
	var lace := StandardMaterial3D.new()
	lace.albedo_color = Color(0.02, 0.018, 0.025, 0.62)
	lace.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lace.cull_mode = BaseMaterial3D.CULL_DISABLED
	Blocks.add_mesh(parent, "Lace", HauntedShapes.lathe(PackedVector2Array([Vector2(0.17, -0.36), Vector2(0.155, -0.2), Vector2(0.15, 0.0)]), lace, 24), Vector3.ZERO)


func _ready() -> void:
	_bonnet = pivot(Vector3.ZERO)
	build(_bonnet)
	_use = handle("Put on the widow's veil", Vector3(0.32, 0.5, 0.32), Vector3(0, -0.1, 0), func(by: Player) -> void: wear(by, _veil == null))


func wear(by: Player, now: bool) -> void:
	sound("haunted_front_cloth", Vector3.ZERO, -10.0, 1.2)
	_bonnet.visible = not now
	_use.prompt = "Take off the veil" if now else "Put on the widow's veil"
	if not now:
		_veil.queue_free()
		_veil = null
		var old := by.camera.get_node_or_null(WORN)
		if old != null:
			old.queue_free()
		return
	_veil = CanvasLayer.new()
	_veil.layer = -1
	var sheet := ColorRect.new()
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lace := ShaderMaterial.new()
	lace.shader = load("res://game/props/haunted/front/front_veil.gdshader") as Shader
	sheet.material = lace
	_veil.add_child(sheet)
	add_child(_veil) # Left behind with the house when the player rides away.
	var hat := Node3D.new()
	hat.name = String(WORN)
	by.camera.add_child(hat)
	hat.position = Vector3(0, 0.1, 0.06)
	build(hat)
	for mesh: Node in hat.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).layers = HotelBallMirror.ONLY_MIRRORS
		(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	by.camera.cull_mask &= ~HotelBallMirror.ONLY_MIRRORS
	Captions.say(self, "It suits you. It suits everybody. That is what it is for.")


func _exit_tree() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if _veil != null and player != null and player.camera.has_node(WORN):
		player.camera.get_node(WORN).queue_free()
