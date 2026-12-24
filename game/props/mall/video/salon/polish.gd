extends "res://game/props/mall/video/shop.gd"
## Thirty shades of nail polish. Take one and paint the plaster hand with it.

const ACROSS := 10
const PITCH := Vector2(0.165, 0.27)
const LOW := 1.02

var _shades: Array = []
var _handle: Interactable
var _mark: Label3D


func _ready() -> void:
	_shades = Building.read_json("res://data/mall_salon.json").polish
	var glass := StandardMaterial3D.new()
	glass.vertex_color_use_as_albedo = true
	glass.vertex_color_is_srgb = true
	glass.roughness = 0.12
	var bottles := MultiMesh.new()
	bottles.transform_format = MultiMesh.TRANSFORM_3D
	bottles.use_colors = true
	bottles.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.02, 0), Vector2(0.024, 0.006), Vector2(0.024, 0.04), Vector2(0.01, 0.05), Vector2(0, 0.05)]), glass, 12)
	bottles.instance_count = _shades.size() * 3
	var caps := MultiMesh.new()
	caps.transform_format = MultiMesh.TRANSFORM_3D
	caps.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.009, 0), Vector2(0.0085, 0.045), Vector2(0, 0.046)]), Blocks.material("#1d1f24 r0.3"), 10)
	caps.instance_count = _shades.size() * 3
	for i: int in _shades.size():
		for copy: int in 3:
			var at := _place(i) + Vector3((copy - 1) * 0.05, 0, 0)
			bottles.set_instance_transform(i * 3 + copy, Transform3D(Basis.IDENTITY, at))
			bottles.set_instance_color(i * 3 + copy, Color(String(_shades[i].color)))
			caps.set_instance_transform(i * 3 + copy, Transform3D(Basis.IDENTITY, at + Vector3(0, 0.05, 0)))
	for many: MultiMesh in [bottles, caps]:
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		add_child(node)
	_mark = words("", 0.03, Vector3.ZERO, Color("4a2246"), "sign")
	_handle = handle("Choose a color", Vector3(ACROSS * PITCH.x, PITCH.y * 3, 0.08), Vector3(0, LOW + PITCH.y * 1.5 - 0.04, 0.12), _take)


func _place(i: int) -> Vector3:
	return Vector3((i % ACROSS - (ACROSS - 1) / 2.0) * PITCH.x, LOW + (2 - i / ACROSS) * PITCH.y, 0.08)


func _aimed() -> int:
	var at := pointed(0.1)
	if at == Vector2.INF:
		return -1
	var column := roundi(at.x / PITCH.x + (ACROSS - 1) / 2.0)
	var row := 2 - floori((at.y - LOW + 0.06) / PITCH.y)
	return row * ACROSS + column if column >= 0 and column < ACROSS and row >= 0 and row < 3 else -1


func _process(_delta: float) -> void:
	var player := visitor()
	if player == null or player.target != _handle:
		_mark.text = ""
		return
	var shade := _aimed()
	_handle.prompt = "Choose a color" if shade < 0 else "Take \"%s\"" % _shades[shade].name
	_mark.text = "" if shade < 0 else String(_shades[shade].name).to_upper()
	if shade >= 0:
		_mark.position = _place(shade) + Vector3(0, 0.135, 0.03)


func _take(player: Player) -> void:
	var shade := maxi(_aimed(), 0)
	var held := Held.new(StringName("polish:%d" % shade), String(_shades[shade].name), Vector3(0.05, 0.1, 0.05))
	Blocks.add_mesh(held, "Bottle", Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.02, 0), Vector2(0.024, 0.006), Vector2(0.024, 0.04), Vector2(0.01, 0.05), Vector2(0, 0.05)]), Blocks.material(String(_shades[shade].color) + " r0.12"), 14), Vector3.ZERO)
	Blocks.add_mesh(held, "Cap", Shapes.lathe(PackedVector2Array([Vector2(0.009, 0), Vector2(0.0085, 0.045), Vector2(0, 0.046)]), Blocks.material("#1d1f24 r0.3"), 12), Vector3(0, 0.05, 0))
	held.data = {"color": _shades[shade].color}
	held.pose = Transform3D(Basis(Vector3.BACK, -0.15), Vector3(0.14, -0.2, -0.36))
	sound("museum_glass_tap", _place(shade), -14.0, 1.3)
	Hands.of(player).take(held)
