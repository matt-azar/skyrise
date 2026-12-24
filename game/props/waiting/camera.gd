class_name WaitingCamera
extends Prop
## Takes the likeness for the folder. The picture is really taken, from the lens,
## of whoever is standing on the marks.

const LENS := Vector3(0, 1.42, 0.24)
const MARK := Vector3(0, 0, 2.35)
const SECONDS := 4

var _shot: SubViewport
var _eye: Camera3D
var _flash: OmniLight3D
var _light: MeshInstance3D
var _busy := false


func _ready() -> void:
	_shot = SubViewport.new()
	_shot.size = Vector2i(560, 560)
	_shot.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_shot.msaa_3d = Viewport.MSAA_4X
	add_child(_shot)
	_eye = Camera3D.new()
	_eye.fov = 34.0
	_shot.add_child(_eye)
	_flash = lamp(LENS + Vector3(0, 0.2, 0.1), Color("fff6e4"), 0.0, 9.0)
	_light = ball(0.012, Vector3(0.09, 1.49, 0.152), "#5a1d10 r0.4")
	handle("Take a photograph", Vector3(0.4, 0.5, 0.4), Vector3(0, 1.46, 0), _on_used)
	words("Stand on the feet.\nLook at the lens.\nThink of nothing you mind.", 0.017, Vector3(0, 1.62, 0.107), WaitingKit.INK, "sign")
	add_to_group(&"waiting_camera")
	FloorManager.when_complete(_join)


func _join() -> void:
	var bureau := WaitingBureau.of(self)
	if bureau != null and bureau.memory.get("photo", false):
		_expose()


## The likeness in the folder, or null before it is taken.
static func picture(near: Node) -> Texture2D:
	var found := near.get_tree().get_first_node_in_group(&"waiting_camera") as WaitingCamera
	return found._shot.get_texture() if found != null else null


func _on_used(player: Player) -> void:
	if _busy:
		return
	_busy = true
	Captions.say(self, "(It counts down from four. There are two feet painted on the floor.)", 3.5)
	var count := create_tween()
	for i: int in SECONDS:
		count.tween_callback(func() -> void:
			sound("beep", LENS, -14.0, 1.0 + i * 0.06)
			_light.set_surface_override_material(0, Blocks.material("#ff5a3a r0.4 g3")))
		count.tween_interval(0.2)
		count.tween_callback(func() -> void: _light.set_surface_override_material(0, Blocks.material("#5a1d10 r0.4")))
		count.tween_interval(0.8)
	count.tween_callback(_take.bind(player))


func _take(player: Player) -> void:
	var on_mark := Vector2(to_local(player.global_position).x, to_local(player.global_position).z - MARK.z).length() < 0.7
	sound("camera_flash", LENS, -4.0)
	_flash.light_energy = 9.0
	_expose()
	var fade := create_tween()
	fade.tween_property(_flash, "light_energy", 0.0, 0.5).set_trans(Tween.TRANS_QUAD)
	fade.tween_interval(1.0)
	fade.tween_callback(_finish.bind(player, on_mark))


func _expose() -> void:
	_eye.global_transform = Transform3D(global_basis.orthonormalized() * Basis(Vector3.UP, PI), to_global(LENS))
	_shot.render_target_update_mode = SubViewport.UPDATE_ONCE


func _finish(player: Player, on_mark: bool) -> void:
	_busy = false
	var bureau := WaitingBureau.of(self)
	if bureau == null:
		return
	var eyes := player.camera.global_position.y - global_position.y
	var inches := roundi((eyes + Player.EYE_BELOW_TOP) / 0.0254)
	if on_mark:
		bureau.memory["height"] = "%d ft %d in%s" % [inches / 12, inches % 12, "" if inches > 62 else ", at the time"]
	else:
		bureau.memory["height"] = "Was elsewhere"
	bureau.put("photo", true)
	sound("waiting_ticket", LENS, -8.0, 0.8)
	Captions.say(self, "(The picture goes in your folder. It came out well.)" if on_mark else "(The picture goes in your folder. You weren't on the feet. It hardly shows.)")
