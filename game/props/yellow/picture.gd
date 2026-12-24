extends YellowProp
## A framed photograph of the room the player came from, taken just after they left it.
## There is one more chair in it than there was.

const SHOT := Vector2i(720, 480)
const SIZE := Vector2(0.72, 0.48)
const ON_FILM := 6 # The render layer that only cameras see. See Theater.ONLY_ON_FILM.

var room := ""

var _film: SubViewport
var _lens: Camera3D
var _chair: Node3D
var _last := ""


func _ready() -> void:
	remember()
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.035, SIZE.y + 0.13, 0.028), Vector3(side * (SIZE.x / 2.0 + 0.05), 0, 0.014), "yellow_oak")
		box(Vector3(SIZE.x + 0.135, 0.035, 0.028), Vector3(0, side * (SIZE.y / 2.0 + 0.05), 0.014), "yellow_oak")
	box(Vector3(SIZE.x + 0.08, SIZE.y + 0.08, 0.01), Vector3(0, 0, 0.005), "#ece4c8 r0.9")
	_film = SubViewport.new()
	_film.size = SHOT
	_film.msaa_3d = Viewport.MSAA_2X
	_film.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_film)
	_lens = Camera3D.new()
	_lens.fov = 68.0
	_lens.cull_mask = 1 | (1 << (ON_FILM - 1))
	_film.add_child(_lens)
	var sheet := QuadMesh.new()
	sheet.size = SIZE
	var ink := YellowLook.paint(Color(1.35, 1.28, 1.12), 0.06, 0.18, _film.get_texture())
	sheet.material = ink
	part(sheet, Vector3(0, 0, 0.0115))
	_chair = pivot(Vector3.ZERO)
	YellowChair.open_parts(_chair)
	_chair.hide()
	for node: Node in _chair.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).layers = 1 << (ON_FILM - 1)
	FloorManager.when_complete(take.bind("hall"))
	every(0.5, _watch)


## Remembers the last room the player was in, and once they are in this one, pictures it.
func _watch() -> void:
	var whole := yellow()
	if whole == null or whole.player() == null:
		return
	whole.player().camera.set_cull_mask_value(ON_FILM, false)
	var here := room_at(whole.walker_at())
	if not here.is_empty():
		_last = here
	elif player_distance() < 7.0 and not _last.is_empty() and _last != room \
			and not whole.is_box_seen(whole.global_transform.affine_inverse() * global_transform.translated(Vector3.DOWN * 0.35), Vector3(0.9, 0.7, 0.1)):
		take(_last)


static func room_at(at: Vector2) -> String:
	for id: String in Yellow.plan().rooms:
		var rect: Array = Yellow.plan().rooms[id]
		if Rect2(rect[0], rect[1], rect[2] - rect[0], rect[3] - rect[1]).has_point(at):
			return id
	return ""


func take(id: String) -> void:
	room = id
	var rect: Array = Yellow.plan().rooms[id]
	var middle := Vector3((rect[0] + rect[2]) / 2.0, 0, (rect[1] + rect[3]) / 2.0)
	var corner := Vector3(rect[0] + 0.45, 2.15, rect[3] - 0.45)
	var home := yellow()
	_lens.global_transform = home.global_transform * Transform3D(Basis.looking_at(middle + Vector3(0.6, 0.35, -0.4) - corner), corner)
	_chair.global_position = home.to_global(middle)
	_chair.look_at(home.to_global(Vector3(corner.x, 0, corner.z)), Vector3.UP, true)
	_chair.show()
	_film.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if is_inside_tree():
		_chair.hide()


func capture() -> Variant:
	return room


func restore(state: Variant) -> void:
	if Yellow.plan().rooms.has(state):
		FloorManager.when_complete(take.bind(String(state)))
