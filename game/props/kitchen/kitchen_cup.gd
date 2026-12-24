class_name KitchenCup
extends Held
## A mug, glass or paper cup. It can be filled at any tap, cooler or coffee
## machine, and drunk in a few sips.

const SIP := 0.25
const HOT_ABOVE := 0.02

## Height, and the inside's radius at the bottom and at the rim.
const INSIDE: Dictionary[String, Vector3] = {
	"mug": Vector3(0.095, 0.034, 0.0365),
	"glass": Vector3(0.12, 0.027, 0.0325),
	"paper_cup": Vector3(0.09, 0.025, 0.0345),
}
const NAMES: Dictionary[String, String] = {"mug": "Mug", "glass": "Glass", "paper_cup": "Paper cup"}
const FLOOR := 0.008

var kind := "mug"
var _drink: MeshInstance3D
var _paint := StandardMaterial3D.new()


func _init(new_id := "mug:white") -> void:
	kind = new_id.get_slice(":", 0)
	var tall := INSIDE[kind].x
	super(StringName(new_id), NAMES[kind], Vector3(0.09, tall, 0.09))
	data = {"water": 0.0, "level": 0.0, "drink": "", "tint": "ffffff", "hot": false}
	pose = Transform3D(Basis(Vector3.UP, -0.5), Vector3(0.19, -0.27, -0.46))
	add_child(Kitchen.model(new_id, _build.bind(new_id)))
	_drink = MeshInstance3D.new()
	_drink.mesh = CylinderMesh.new()
	(_drink.mesh as CylinderMesh).height = 1.0
	(_drink.mesh as CylinderMesh).radial_segments = 24
	(_drink.mesh as CylinderMesh).rings = 0
	_paint.roughness = 0.06
	_drink.mesh.surface_set_material(0, _paint)
	add_child(_drink)
	on_use = drink
	show_state()


static func _build(root: Node3D, look: String) -> void:
	match look.get_slice(":", 0):
		"mug":
			var style := look.get_slice(":", 1)
			var known: Dictionary = Kitchen.data().mugs.get(style, {})
			var paint := String(known.get("paint", "#eceae4")) + " r0.22"
			Kitchen.turned(root, [Vector2(0, 0.002), Vector2(0.034, 0.002), Vector2(0.035, 0), Vector2(0.0385, 0.003), Vector2(0.0405, 0.01),
					Vector2(0.0405, 0.092), Vector2(0.039, 0.095), Vector2(0.037, 0.093), Vector2(0.0365, 0.012), Vector2(0.034, 0.007), Vector2(0, 0.006)], paint)
			var grip: Array[Vector3] = []
			for i: int in 9:
				var angle := lerpf(-1.35, 1.35, i / 8.0)
				grip.append(Vector3(0.036 + cos(angle) * 0.031, 0.049 + sin(angle) * 0.029, 0))
			Kitchen.pipe(root, grip, 0.0052, paint)
			var lines: PackedStringArray = String(known.get("text", "")).split("\n")
			for i: int in lines.size():
				if not lines[i].is_empty():
					Kitchen.print_on(root, lines[i], 0.013, Vector3(0, 0.05 + (lines.size() - 1) * 0.0075 - i * 0.015, 0.0412),
							String(known.get("ink", "#26282a")), "bold", 0.034)
		"glass":
			var clear := (Blocks.material("#dcecee r0.04 a0.24") as StandardMaterial3D)
			clear.cull_mode = BaseMaterial3D.CULL_DISABLED
			Kitchen.turned(root, [Vector2(0, 0), Vector2(0.027, 0), Vector2(0.029, 0.003), Vector2(0.0345, 0.119), Vector2(0.0335, 0.12), Vector2(0.0325, 0.118),
					Vector2(0.027, 0.01), Vector2(0, 0.008)], "#dcecee r0.04 a0.24")
		"paper_cup":
			Kitchen.turned(root, [Vector2(0, 0.004), Vector2(0.0255, 0.004), Vector2(0.026, 0), Vector2(0.0285, 0.03)], "#f1eee6 r0.8")
			Kitchen.turned(root, [Vector2(0.0285, 0.03), Vector2(0.0315, 0.055)], "#d88a28 r0.7")
			Kitchen.turned(root, [Vector2(0.0315, 0.055), Vector2(0.0353, 0.088), Vector2(0.0368, 0.0885), Vector2(0.0368, 0.0905), Vector2(0.0348, 0.0905),
					Vector2(0.025, 0.006), Vector2(0, 0.006)], "#f1eee6 r0.8")


func level() -> float:
	return data.level


func is_full() -> bool:
	return level() > 0.9


## Adds some of a drink. Mixing gives something in between.
func pour(new_drink: String, tint: Color, amount: float, hot := false) -> void:
	var before := level()
	var after := minf(before + amount, 1.0)
	var mixed := tint if before < 0.01 else Color(String(data.tint)).lerp(tint, (after - before) / maxf(after, 0.001))
	if before < 0.01 or data.drink == new_drink:
		data.drink = new_drink
	elif not String(data.drink).ends_with("and " + new_drink.to_lower()):
		data.drink = String(data.drink).get_slice(" and ", 0) + " and " + new_drink.to_lower()
	data.tint = mixed.to_html(false)
	data.level = after
	data.water = after if data.drink == "Water" else 0.0
	if hot:
		data.hot = true
	show_state()


func heat() -> void:
	if level() > HOT_ABOVE:
		data.hot = true
	show_state()


func go_cold() -> void:
	data.hot = false
	show_state()


func drink(player: Player) -> void:
	if level() <= 0.0:
		return
	if not data.get("tasted", false):
		data.tasted = true
		Captions.say(self, _taste())
	data.level = maxf(level() - SIP, 0.0) if level() - SIP > 0.03 else 0.0
	Sounds.play(player.camera, "slurp", Vector3(0, -0.1, -0.3), -11.0, 0.9 + 0.25 * (1.0 - level()))
	if data.level <= 0.0:
		Facts.announce(&"device_used", "drank:" + String(data.drink))
		data.merge({"drink": "", "hot": false, "tasted": false}, true)
	data.water = data.level if data.drink == "Water" else 0.0
	show_state()


func _taste() -> String:
	var lines: Dictionary = Kitchen.data().tastes
	if String(data.drink).contains(" and "):
		return lines["mixed"]
	var line: String = lines.get(String(data.drink) + (", hot" if data.hot else ""), "")
	return line if not line.is_empty() else lines.get(data.drink, "")


## Makes the look and the words match `data`.
func show_state() -> void:
	var inside := INSIDE[kind]
	var full := level()
	_drink.visible = full > 0.01
	if _drink.visible:
		var mesh := _drink.mesh as CylinderMesh
		var top := FLOOR + full * (inside.x * 0.9 - FLOOR)
		mesh.bottom_radius = inside.y * 0.985
		mesh.top_radius = lerpf(inside.y, inside.z, top / inside.x) * 0.985
		_drink.scale.y = top - FLOOR
		_drink.position.y = (top + FLOOR) / 2.0
		_paint.albedo_color = Color(Color(String(data.tint)), 0.45 if data.drink == "Water" else 1.0)
		_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if data.drink == "Water" else BaseMaterial3D.TRANSPARENCY_DISABLED
	title = NAMES[kind] if full <= 0.01 else "%s of %s" % [NAMES[kind], ("hot " if data.hot and data.drink == "Water" else "") + String(data.drink).to_lower()]
	verb = "Drink" if full > 0.01 else ""
	if data.hot and full > 0.01:
		if not has_node(^"Steam"):
			Kitchen.warm(self, inside.x)
	else:
		Kitchen.cool(self)
	var hands := get_parent() as Hands
	if hands != null and hands.item == self:
		hands.describe()


func _enter_tree() -> void:
	set_process(get_parent() is Hands)


## A tap only sets `data.water`, so notice when it does.
func _process(_delta: float) -> void:
	var known: float = data.level if data.drink == "Water" else 0.0
	if absf(float(data.water) - known) < 0.001:
		return
	if data.water > known:
		data.merge({"drink": "Water", "tint": "c8dfe6", "level": minf(data.water, 0.95), "hot": false, "tasted": false}, true)
	else:
		data.level = data.water
	data.water = data.level
	show_state()
