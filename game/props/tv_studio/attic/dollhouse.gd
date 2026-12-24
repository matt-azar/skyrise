extends Prop
## A dollhouse of this very building. A window lights for every level the player
## has been to. Under the roof is a tiny attic, with a tiny puppet stage in it.

const ROWS := 88
const ROW := 0.0165
const FOOT := 0.46
const ACROSS := 9
const WIDE := 0.54
const DEEP := 0.4

var lights_on := true

var _lit: MeshInstance3D
var _dark: MeshInstance3D
var _switch: Interactable
var _lamp: OmniLight3D
var _curtain: Array[Node3D] = []


func _ready() -> void:
	remember()
	_build_shaft()
	_draw_windows()
	_switch = handle("", Vector3(0.62, 1.5, 0.1), Vector3(0, 1.2, 0.26), func(_by: Player) -> void:
		lights_on = not lights_on
		sound("switch", Vector3(0, 1, 0.2), -8.0, 1.5)
		_show())
	_build_attic()
	var peek := station("Look into the tiny attic", "[Esc]  Step back", Vector3(0.6, 0.34, 0.2), Vector3(0, 2.1, 0.22), Vector3(0.0, 2.115, 0.52), Vector3(0, 2.05, 0))
	peek.field_of_view = 45.0
	peek.began.connect(_peek)
	_show()


func capture() -> Variant:
	return lights_on


func restore(state: Variant) -> void:
	lights_on = bool(state)
	_show()


## The levels with a light in the window.
static func visited() -> Array[int]:
	var found: Array[int] = [45] # This one was lit before the player came.
	for level: int in range(1, ROWS + 1):
		if level != 45 and Facts.has("floor_entered:%d" % level):
			found.append(level)
	return found


## The upper walls go straight up, like the real ones. They cover the narrower
## boxes in the prop's data, which would need a new bake to change.
func _build_shaft() -> void:
	const LOW := 1.31
	const HIGH := 1.93
	box(Vector3(WIDE, HIGH - LOW, DEEP), Vector3(0, (LOW + HIGH) / 2.0, 0), "#c9bfa8 r0.8")
	for x: float in [-0.27, -0.09, 0.09, 0.27]:
		box(Vector3(0.014, HIGH - LOW, DEEP + 0.01), Vector3(x, (LOW + HIGH) / 2.0, 0), "#b8ad95 r0.8")
	box(Vector3(WIDE + 0.03, 0.02, DEEP + 0.03), Vector3(0, 1.94, 0), "#b08a45 r0.3 m1")


func _draw_windows() -> void:
	var been := visited()
	var tools: Array[SurfaceTool] = []
	for id: String in ["#ffcf7a g2.6", "#23304c r0.15"]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(Blocks.material(id))
		tools.append(tool)
	var pane := Blocks.box_mesh(Vector3(0.028, ROW * 0.62, 0.004), "#23304c r0.15")
	for level: int in range(3, ROWS + 1):
		for face: int in 4:
			var along := WIDE if face % 2 == 0 else DEEP
			var out := DEEP if face % 2 == 0 else WIDE
			var count := floori(along / (WIDE / ACROSS))
			for i: int in count:
				var turn := Basis(Vector3.UP, face * PI / 2.0)
				var at := turn * Vector3((i - (count - 1) / 2.0) * along / count, FOOT + level * ROW, out / 2.0 + 0.002)
				var is_lit := level in been and (i * 7 + level * 3 + face) % 3 != 0
				tools[0 if is_lit else 1].append_from(Shapes.loose(pane), 0, Transform3D(turn, at))
	var meshes: Array[MeshInstance3D] = []
	for tool: SurfaceTool in tools:
		meshes.append(part(tool.commit(), Vector3.ZERO))
	_lit = meshes[0]
	_dark = meshes[1]


func _build_attic() -> void:
	const FLOOR := 1.97
	var room := pivot(Vector3(0, FLOOR, 0))
	_lamp = lamp(Vector3(0.0, FLOOR + 0.16, 0.06), Color("ffd08a"), 0.35, 0.7)
	# Everything in the big attic, at one twelfth the size.
	AtticKit.box(room, Vector3(0.15, 0.13, 0.02), Vector3(-0.04, 0.065, -0.02), "#14213d r0.7")
	AtticKit.box(room, Vector3(0.105, 0.052, 0.004), Vector3(-0.04, 0.085, -0.009), "#e8a24a g0.5")
	for i: int in 3:
		AtticKit.box(room, Vector3(0.15, 0.007, 0.003), Vector3(-0.04, 0.02 + i * 0.01, -0.009), [AtticKit.TEAL, AtticKit.MUSTARD, AtticKit.ORANGE][i])
	for i: int in 4:
		AtticKit.ball(room, Vector3(0.014, 0.022, 0.012), Vector3(-0.076 + i * 0.024, 0.066, -0.002), ["#7a4a2a r1", "#d8a52c r0.5", "#1c2c52 r0.8", "#f0dfae r0.8"][i], Vector3.ZERO, 10)
	for side: float in [-1.0, 1.0]:
		var half := pivot(Vector3(-0.04 + side * 0.054, 0.085, -0.004), room)
		AtticKit.box(half, Vector3(0.054, 0.054, 0.004), Vector3(-side * 0.027, 0, 0), "#8c3a1c r0.95")
		half.scale.x = 0.2
		_curtain.append(half)
	for row: int in 2:
		for i: int in 4:
			AtticKit.rounded(room, Vector3(0.02, 0.006, 0.02), 0.002, Vector3(-0.085 + i * 0.03, 0.004, 0.05 + row * 0.03), [AtticKit.ORANGE, AtticKit.TEAL, AtticKit.MUSTARD][(i + row) % 3])
	AtticKit.box(room, Vector3(0.05, 0.02, 0.03), Vector3(0.12, 0.012, 0.02), "#7a4a2a r0.7")
	# And a dollhouse, with one window lit.
	AtticKit.box(room, Vector3(0.022, 0.1, 0.018), Vector3(0.12, 0.072, 0.02), "#d9cfb8 r0.7")
	AtticKit.box(room, Vector3(0.006, 0.003, 0.002), Vector3(0.122, 0.076, 0.0295), "#ffd98a g4")
	AtticKit.ring(room, 0.032, 0.004, Vector3(0.05, 0.13, -0.095), "#8a5634 r0.7")
	AtticKit.cut(room, AtticKit.disc(0.03), 0.002, Vector3(0.05, 0.13, -0.097), "#1c2a52 r0.6")
	AtticKit.cut(room, AtticKit.disc(0.012), 0.002, Vector3(0.055, 0.135, -0.095), "#f4dca0 g0.8")
	AtticKit.fuse(room)


## The tiny curtain closes a moment after somebody looks.
func _peek() -> void:
	fact("tv_dollhouse")
	await get_tree().create_timer(3.5, false).timeout
	if is_inside_tree():
		for half: Node3D in _curtain:
			create_tween().tween_property(half, "scale:x", 1.0 if half.scale.x < 0.5 else 0.2, 1.4)


func _show() -> void:
	_switch.prompt = "Turn off the dollhouse" if lights_on else "Light the dollhouse"
	_lit.mesh.surface_set_material(0, Blocks.material("#ffcf7a g2.6" if lights_on else "#23304c r0.15"))
	_lamp.visible = lights_on
