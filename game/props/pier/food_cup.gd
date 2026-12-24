class_name PierFoodCup
extends Node3D
## A paper cup, or a tall glass, and what is in it. Its origin is under the middle.

const TALL := 0.125
const LOW := 0.033 # Its width at the bottom, and at the top.
const HIGH := 0.045

var level := 0.0 # 0 to 1.
var tint := Color("ecd98a")
var ice := 0
var is_glass := false

var _liquid: MeshInstance3D
var _paint := StandardMaterial3D.new()
var _ice: Node3D
var _foam: MeshInstance3D


static func make(glass := false, stripe := PierFood.CORAL) -> PierFoodCup:
	var cup := new() as PierFoodCup
	cup.is_glass = glass
	var wall := BowlingAssembly.new()
	var skin := "#c8dcd8 r0.08 a0.24" if glass else PierFood.PAPER
	wall.lathe([Vector2(0, 0.002), Vector2(LOW, 0), Vector2(HIGH, TALL), Vector2(HIGH + 0.0016, TALL + 0.001), Vector2(HIGH - 0.0004, TALL + 0.002), Vector2(LOW - 0.001, 0.004), Vector2(0, 0.0045)], Vector3.ZERO, skin, Vector3.ZERO, 24)
	if not glass:
		for i: int in 3:
			var t := 0.3 + 0.16 * i
			var far := lerpf(LOW, HIGH, t) + 0.0004
			wall.lathe([Vector2(far, 0), Vector2(far + 0.0005, 0.009)], Vector3(0, TALL * t, 0), stripe, Vector3.ZERO, 24)
	cup._add(wall.build())
	cup._paint.roughness = 0.12
	cup._liquid = cup._add(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.96, 0), Vector2(1, 1), Vector2(0, 1)]), cup._paint, 20))
	cup._ice = Node3D.new()
	cup.add_child(cup._ice)
	cup._foam = cup._add(Shapes.lathe(PackedVector2Array([Vector2(1, 0), Vector2(0.97, 0.004), Vector2(0.6, 0.006), Vector2(0, 0.005)]), Blocks.material("#e9dcc0 r0.9"), 20))
	cup.show_level(0.0)
	return cup


func _add(mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	return node


func show_level(new_level: float, foam := 0.0) -> void:
	level = clampf(new_level, 0.0, 1.0)
	var up := 0.006 + (TALL - 0.014) * level
	var wide := lerpf(LOW, HIGH, up / TALL) - 0.0012
	_liquid.visible = level > 0.01
	_liquid.scale = Vector3(wide, up - 0.005, wide)
	_liquid.position.y = 0.005
	_paint.albedo_color = Color(tint, 0.78) if is_glass else tint
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if is_glass else BaseMaterial3D.TRANSPARENCY_DISABLED
	_foam.visible = foam > 0.02 and level > 0.05
	_foam.scale = Vector3(wide, 0.4 + foam * 2.0, wide)
	_foam.position.y = up
	_ice.position.y = maxf(up - 0.016, 0.008)


## Adds liquid of another color and blends the two.
func pour(more: float, color: Color, foam := 0.0) -> void:
	var total := level + more
	tint = tint.lerp(color, more / total) if level > 0.01 else color
	show_level(total, foam)


func add_ice() -> void:
	var cube := MeshInstance3D.new()
	cube.mesh = Blocks.rounded_mesh(Vector3.ONE * 0.021, 0.004, "#dfeaea r0.1 a0.6")
	var turn := ice * 2.3
	cube.position = Vector3(sin(turn) * 0.016, 0.004 * (ice % 2), cos(turn) * 0.016)
	cube.rotation = Vector3(turn, turn * 1.7, turn * 0.6)
	cube.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_ice.add_child(cube)
	ice += 1


## Puts it in a form the player can carry and drink. `last` is said at the end.
func serve(title: String, sips: int, last: String) -> Held:
	var held := Held.new(&"cup", title, Vector3(0.09, TALL, 0.09))
	transform = Transform3D.IDENTITY
	held.add_child(self)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.12, 0, 0)), Vector3(0.18, -0.27, -0.42))
	var full := level
	PierFood.edible(held, "Drink", sips, "pier_food_sip", func(left: int) -> void: show_level(full * left / sips), func(player: Player) -> void:
		show_level(0.0)
		held.title = "Paper cup"
		if not last.is_empty():
			Captions.say(player, last, 3.0))
	return held
