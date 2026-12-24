extends Prop
## Ten hats and a mirror. The mirror shows the shop, and the hat, and that is all.

const Stock := preload("res://game/props/mall/west15/stock.gd")
const EYE := Vector3(0, 1.6, 0.86)
const GLASS := Vector2(0.62, 0.86)
const GLASS_AT := Vector3(0, 1.62, 0.09)
## Where each hat sits, to the left and right of the mirror.
const PEGS: Array[Vector3] = [
	Vector3(-1.02, 1.93, 0.17), Vector3(-0.62, 1.67, 0.17), Vector3(-1.02, 1.43, 0.17), Vector3(-0.62, 1.17, 0.17), Vector3(-1.02, 0.95, 0.19),
	Vector3(1.02, 1.93, 0.17), Vector3(0.62, 1.67, 0.17), Vector3(1.02, 1.43, 0.17), Vector3(0.62, 1.17, 0.17), Vector3(1.02, 0.95, 0.19),
]

## The hat on trial: an index into Stock.HATS.
var trying := 0

var _station: PropStation
var _pegs: Array[MeshInstance3D] = []
var _handles: Array[Interactable] = []
var _here: Array[bool] = []
var _on: MeshInstance3D
var _picture: SubViewport
var _camera: Camera3D
var _since := 0.0
var _turn := Vector2.ZERO
var _took := false


func _ready() -> void:
	for i: int in PEGS.size():
		_here.append(true)
		_pegs.append(Stock.model("hat_" + String(Stock.HATS[i][0]), self, PEGS[i], -14.0 * signf(PEGS[i].x)))
		_handles.append(handle("Take the " + String(Stock.HATS[i][1]).to_lower(), Vector3(0.3, 0.2, 0.28), PEGS[i] + Vector3(0, 0.05, 0.03), _peg.bind(i)))
	_make_mirror()
	_on = part(null, Vector3.ZERO)
	_on.visible = false
	_station = station("Try on hats", "[A] [D]  Another hat      [Mouse]  Turn your head      [Space]  Keep it", Vector3(0.56, 0.8, 0.1), Vector3(0, 1.6, 0.16), EYE, GLASS_AT)
	_station.field_of_view = 62.0
	_station.pressed.connect(_pressed)
	_station.began.connect(func() -> void:
		_took = false
		_turn = Vector2.ZERO
		if Hands.has(self, "hat"): # Look at the one already in hand.
			var id := String(Hands.carried(self).data.hat)
			Hands.of(_station.player).discard()
			_put_back(id)
			trying = _index(id)
		_try(0))
	_station.finished.connect(_finished)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var way := camera.global_position - to_global(GLASS_AT)
	_since += delta
	if _station.in_use():
		_on.transform = Transform3D(Basis.from_euler(Vector3(-0.05 + _turn.y, PI + _turn.x, 0)), EYE + Vector3(0, 0.085, 0.02))
	elif way.length() > 5.0 or way.dot(global_basis.z) < 0.0 or _since < 0.4:
		return
	_since = 0.0
	_picture.render_target_update_mode = SubViewport.UPDATE_ONCE


func _pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_turn -= (event as InputEventMouseMotion).screen_relative * 0.003
		_turn = _turn.clamp(Vector2(-0.9, -0.35), Vector2(0.9, 0.35))
	elif event.is_action_pressed(&"right"):
		_try(1)
	elif event.is_action_pressed(&"left"):
		_try(-1)
	elif event.is_action_pressed(&"fire") and _station.is_held() and _here[trying]:
		_took = true
		var player := _station.player
		var id := String(Stock.HATS[trying][0])
		_here[trying] = false
		_station.leave()
		Hands.of(player).take(Stock.hat(id))
		_show()


func _finished() -> void:
	_on.visible = false
	if not is_inside_tree():
		return
	if not _took and _here[trying]: # Someone else would like it, then.
		_here[trying] = false
		get_tree().call_group(Stock.FOLK, &"offer_hat", String(Stock.HATS[trying][0]))
	_show()


func _try(step: int) -> void:
	if not _here.has(true):
		_on.visible = false
		Captions.say(self, "No hats left. Somebody has them.")
		return
	for i: int in Stock.HATS.size():
		trying = wrapi(trying + (step if i > 0 or step != 0 else 0), 0, Stock.HATS.size())
		if _here[trying]:
			break
		step = step if step != 0 else 1
	var info: Array = Stock.HATS[trying]
	_on.mesh = Stock.mesh("hat_" + String(info[0]))
	_on.visible = true
	sound("museum_cloth", EYE, -16.0, randf_range(1.1, 1.3))
	Captions.say(self, "%s. %s" % [info[1], info[2]], 6.0)
	_show()


func _peg(player: Player, i: int) -> void:
	sound("museum_cloth", PEGS[i], -12.0, 1.2)
	if Hands.has(self, "hat"):
		var id := String(Hands.carried(self).data.hat)
		Hands.of(player).discard()
		_put_back(id)
	elif _here[i]:
		_here[i] = false
		Hands.of(player).take(Stock.hat(String(Stock.HATS[i][0])))
	elif get_tree().get_nodes_in_group(Stock.FOLK).any(func(folk: Node) -> bool: return folk.call(&"wants_hat", Stock.HATS[i][0])):
		Captions.say(self, "An empty peg. One of the mannequins looks pleased.")
	else:
		_here[i] = true # The next one from the drawer below.
	_show()


func _put_back(id: String) -> void:
	_here[_index(id)] = true
	_show()


func _index(id: String) -> int:
	for i: int in Stock.HATS.size():
		if Stock.HATS[i][0] == id:
			return i
	return 0


func _show() -> void:
	for i: int in _pegs.size():
		_pegs[i].visible = _here[i] and not (_station.in_use() and i == trying)
		_handles[i].prompt = "Take the " + String(Stock.HATS[i][1]).to_lower() if _here[i] else "Look at the empty peg"


## A camera as far behind the glass as the viewer is in front of it sees what a
## mirror would. Everything behind the glass is cut away.
func _make_mirror() -> void:
	_picture = SubViewport.new()
	_picture.size = Vector2i(370, 512)
	_picture.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_picture)
	_camera = Camera3D.new()
	_picture.add_child(_camera)
	_camera.add_to_group(Stock.EYES)
	var away := EYE.z - GLASS_AT.z
	_camera.fov = rad_to_deg(2.0 * atan(GLASS.y / 2.0 / away))
	_camera.near = away + 0.01
	_camera.far = 45.0
	_camera.global_transform = global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(0, GLASS_AT.y, GLASS_AT.z - away))
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_texture = _picture.get_texture()
	glass.albedo_color = Color(0.93, 0.95, 0.95)
	part(_oval(GLASS, glass), GLASS_AT)
	part(_oval(GLASS + Vector2.ONE * 0.09, Blocks.material("brass")), GLASS_AT - Vector3(0, 0, 0.012))
	part(_oval(GLASS + Vector2.ONE * 0.14, Blocks.material("#4a2246 r0.4")), GLASS_AT - Vector3(0, 0, 0.02))


func _oval(size: Vector2, material: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	for i: int in 48:
		for corner: Vector2 in [Vector2.ZERO, Vector2.from_angle(-TAU * i / 48.0), Vector2.from_angle(-TAU * (i + 1) / 48.0)]:
			tool.set_normal(Vector3.BACK)
			tool.set_uv(Vector2(0.5 - corner.x / 2.0, 0.5 - corner.y / 2.0)) # Left and right change places.
			tool.add_vertex(Vector3(corner.x * size.x / 2.0, corner.y * size.y / 2.0, 0))
	return tool.commit()
