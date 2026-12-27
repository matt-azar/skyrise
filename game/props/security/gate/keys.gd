extends Prop
## A numbered key tag for each visitor, one for each cell of the tower. The tag
## for 51 is missing.

const COLUMNS := 22
const ROWS := 4
const STEP := 0.08
const TALL := 0.216 # From one row to the next.
const CORNER := Vector3(-0.84, 1.93, 0.034) # The first hook of the top row.
const MISSING := 51
const HINT := "[Arrows]  Choose     [Space]  Take it     [Esc]  Leave"

## The number of the key that is out, or 0.
var taken := 0
var at := 1

var _net: SecurityNet
var _keys := MultiMesh.new()
var _station: PropStation
var _ring: MeshInstance3D


func _ready() -> void:
	_net = SecurityNet.of(self)
	var board := QuadMesh.new()
	board.size = Vector2(1.92, 0.872)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("res://art/textures/security/gate_keys.webp") as Texture2D
	paint.roughness = 0.6
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	board.material = paint
	part(board, Vector3(0, 1.545, 0.032))
	_keys.transform_format = MultiMesh.TRANSFORM_3D
	_keys.mesh = _key_mesh()
	_keys.instance_count = COLUMNS * ROWS
	var node := MultiMeshInstance3D.new()
	node.multimesh = _keys
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.visibility_range_end = 16.0
	add_child(node)
	_ring = box(Vector3(0.074, 0.17, 0.003), Vector3.ZERO, "#ffb040 r0.4 g1 a0.35")
	_ring.hide()
	_station = station("Take a key", HINT, Vector3(1.9, 0.9, 0.12), Vector3(0, 1.55, 0.05), Vector3(0, 1.56, 1.15), Vector3(0, 1.54, 0))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_on_began)
	_station.finished.connect(func() -> void: _ring.hide())
	_show()


static func _key_mesh() -> Mesh:
	var steel := Blocks.material("#c4b68c r0.35 m0.8")
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(steel)
	tool.append_from(Shapes.loose(Shapes.lathe(PackedVector2Array([Vector2(0.009, 0), Vector2(0.016, 0), Vector2(0.016, 0.004), Vector2(0.009, 0.004)]), steel, 12)), 0, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, -0.012, 0)))
	tool.append_from(Shapes.loose(Shapes.tube(PackedVector3Array([Vector3(0, -0.026, 0.002), Vector3(0, -0.095, 0.002)]), 0.0036, steel, 6)), 0, Transform3D.IDENTITY)
	for y: float in [-0.078, -0.092]:
		tool.append_from(Shapes.loose(Shapes.prism(PackedVector2Array([Vector2(0, -0.005), Vector2(0.017, -0.005), Vector2(0.017, 0.004), Vector2(0, 0.004)]), 0.004, steel)), 0, Transform3D(Basis.IDENTITY, Vector3(0, y, 0.002)))
	return tool.commit()


## Under its number on the board.
func spot(number: int) -> Vector3:
	var row := ROWS - 1 - (number - 1) / COLUMNS
	return CORNER + Vector3((number - 1) % COLUMNS * STEP, -row * TALL - 0.055, 0.004)


func _show() -> void:
	for i: int in COLUMNS * ROWS:
		var away := i + 1 == taken or i + 1 == MISSING
		_keys.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (0.0001 if away else 1.0)) * Basis(Vector3.BACK, sin(i * 7.7) * 0.05), spot(i + 1)))


func _on_began() -> void:
	if Hands.has(self, "security_key"):
		Hands.of(_station.player).discard()
		taken = 0
		sound("security_gate_key", spot(at), -8.0)
		_show()
	_ring.show()
	_point_at(at)


func _point_at(number: int) -> void:
	at = number
	_ring.position = spot(number) + Vector3(0, -0.045, 0.002)
	var cell := _net.cells[number - 1]
	_station.say_hint("%d   %s     %s" % [number, cell.title, HINT])


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire") and _station.is_held():
		take(at)
		return
	for key: Array in [[&"left", -1], [&"right", 1], [&"forward", COLUMNS], [&"back", -COLUMNS]]:
		if event.is_action_pressed(key[0], true):
			var next := at + int(key[1])
			if next >= 1 and next <= COLUMNS * ROWS:
				sound("click", spot(next), -20.0, 1.4)
				_point_at(next)


func take(number: int) -> void:
	if number == MISSING:
		Captions.say(self, "This tag is missing.")
		return
	if number == taken:
		Captions.say(self, "You have already taken this one.")
		return
	var player := _station.player
	taken = number
	sound("security_gate_key", spot(number), -6.0)
	_show()
	var held := Held.new(StringName("security_key:%d" % number), "Key tag %d" % number, Vector3(0.05, 0.01, 0.12))
	var key := MeshInstance3D.new()
	key.mesh = _keys.mesh
	key.transform = Transform3D(Basis.from_euler(Vector3(-0.5, 0.4, 0.2)), Vector3(0, 0.06, 0))
	held.add_child(key)
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.13, -0.17, -0.34))
	held.verb = "Look at it"
	var title: String = _net.cells[number - 1].title
	held.on_use = func(by: Player) -> void: Captions.say(by, "Visitor's key, number %d. The tag says %s." % [number, title.capitalize()])
	_station.leave()
	if player != null:
		Hands.of(player).take(held)
