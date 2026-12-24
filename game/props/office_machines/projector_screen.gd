class_name MeetingScreen
extends Prop
## A screen that pulls down out of a case on the wall. The origin is on the
## ground under the middle of the case, facing +Z.

const WIDE := 2.4
const TOP := 2.44
const LONG := 1.42
const UP := 0.03 # What shows when it is rolled up.
const OUT := 0.13 # From the wall.

var is_down := false

var _cloth: MeshInstance3D
var _bar: Node3D
var _handle: Interactable
var _cover: Interactable # Over the cloth, so nobody uses the board behind it.
var _slide: MeshInstance3D
var _spill: OmniLight3D


func _ready() -> void:
	remember()
	_cloth = box(Vector3(WIDE, 1.0, 0.002), Vector3.ZERO, "#e9e7e0 r0.95")
	_bar = pivot(Vector3.ZERO)
	OfficeItems.add(_bar, OfficeItems.merge([
		[Blocks.rounded_mesh(Vector3(WIDE + 0.04, 0.03, 0.02), 0.008, "plastic_black"), Transform3D.IDENTITY],
		[Shapes.tube(PackedVector3Array([Vector3(-0.05, -0.012, 0), Vector3(-0.04, -0.05, 0), Vector3(0.04, -0.05, 0), Vector3(0.05, -0.012, 0)]), 0.004, Blocks.material("chrome")), Transform3D.IDENTITY],
	]))
	_handle = handle("", Vector3(WIDE, 0.16, 0.08), Vector3(0, -0.02, 0), func(_player: Player) -> void: pull(not is_down), _bar)
	_cover = handle("Raise the screen", Vector3(WIDE, LONG, 0.02), Vector3(0, TOP - LONG / 2.0, OUT), func(_player: Player) -> void: pull(false))
	pull(false, true)


func capture() -> Variant:
	return is_down


func restore(state: Variant) -> void:
	pull(bool(state), true)


func pull(down: bool, instant := false) -> void:
	is_down = down
	_handle.prompt = "Raise the screen" if down else "Pull down the screen"
	_cover.collision_layer = Interactable.LAYER if down else 0
	if instant:
		_hang(LONG if down else UP)
		if _slide != null:
			_slide.visible = down
		return
	sound("screen_pull", Vector3(0, TOP, OUT), -6.0, 1.0 if down else 1.15)
	var tween := create_tween().set_trans(Tween.TRANS_BACK if down else Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT if down else Tween.EASE_IN_OUT)
	tween.tween_method(_hang, UP if down else LONG, LONG if down else UP, 0.9 if down else 0.7)
	if not down and _slide != null:
		_slide.hide()
	elif _slide != null:
		tween.tween_callback(_slide.show)


## Shows a picture on the screen, or nothing. Without one it makes no light.
func show_picture(picture: Texture2D) -> void:
	if picture == null:
		if _slide != null:
			_slide.queue_free()
			_spill.queue_free()
		_slide = null
		_spill = null
		return
	if _slide == null:
		var quad := QuadMesh.new()
		quad.size = Vector2(2.2, 1.2375)
		var light := StandardMaterial3D.new()
		light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		light.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		quad.material = light
		_slide = part(quad, Vector3(0, TOP - LONG + 0.68, OUT + 0.003))
		_slide.visible = is_down
		_spill = lamp(Vector3(0, 1.7, OUT + 0.7), Color("cfdcf0"), 0.5, 4.0, _slide)
		_spill.position = Vector3(0, 0, 0.7)
	((_slide.mesh as QuadMesh).material as StandardMaterial3D).albedo_texture = picture


func _hang(long: float) -> void:
	_cloth.scale.y = maxf(long, 0.01)
	_cloth.position = Vector3(0, TOP - long / 2.0, OUT)
	_bar.position = Vector3(0, TOP - long, OUT)
