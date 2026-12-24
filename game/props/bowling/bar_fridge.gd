extends "res://game/props/hinged.gd"
## The little fridge under the back bar, full of house lager.

const EACH := 7

var _bottles: Array[MultiMesh] = []
var _shelves: Array[Interactable] = []


func _init() -> void:
	door = Vector3(0.56, 0.73, 0.03)
	at = Vector3(0, 0.475, 0.235)
	material = "#b9bdc0 r0.32 m1"
	title = "the fridge"


func _ready() -> void:
	for row: int in 2:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		many.use_custom_data = true
		many.mesh = BarDrinks.bottle_mesh("beer")
		many.instance_count = EACH * 2
		for i: int in many.instance_count:
			many.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(-0.225 + (i % EACH) * 0.075, [0.12, 0.466][row], -0.08 + (i / EACH) * 0.09)))
			many.set_instance_color(i, Color("7a3c10").srgb_to_linear())
			many.set_instance_custom_data(i, Color(12, 0.85, 0.5, 0.15 * sin(i * 2.7)))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = BarDrinks.bottle_paint("beer", true)
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		add_child(node)
		_bottles.append(many)
		_shelves.append(handle("Take a cold bottle", Vector3(0.52, 0.25, 0.3), Vector3(0, [0.24, 0.59][row], -0.02), _take.bind(row)))
	super()


func _swing(now: bool, instant := false) -> void:
	super(now, instant)
	for shelf: Interactable in _shelves:
		shelf.enabled = now


func _take(player: Player, row: int) -> void:
	var many := _bottles[row]
	var left := many.visible_instance_count if many.visible_instance_count >= 0 else many.instance_count
	if left <= 1: # There is always one more behind it.
		left = many.instance_count + 1
	many.visible_instance_count = left - 1
	sound("bowling_bar_clink", _shelves[row].position, -14.0, 0.7)
	Hands.of(player).take(cold_bottle())


static func cold_bottle() -> Held:
	var bottle := BarDrinks.one_bottle("beer", Color("7a3c10"), 12, 0.85)
	var item := Held.new(&"beer_bottle", "Eleventh Frame Lager", Vector3(0.065, 0.217, 0.065))
	item.pose = Transform3D(Basis(Vector3.RIGHT, 0.1), Vector3(0.18, -0.33, -0.42))
	item.add_child(bottle)
	item.verb = "Open"
	item.data = {"left": 0.85, "open": false}
	item.on_use = func(player: Player) -> void:
		if not item.data.open:
			item.data.open = true
			item.verb = "Sip"
			(bottle.material_override as ShaderMaterial).set_shader_parameter(&"cap", Color("8a5220"))
			Sounds.play(player.camera, "bowling_bar_cap", Vector3(0.1, -0.2, -0.4), -8.0)
		elif item.data.left > 0.0:
			item.data.left = maxf(float(item.data.left) - 0.17, 0.0)
			(bottle.material_override as ShaderMaterial).set_shader_parameter(&"look", Vector4(12, item.data.left, 0, 0))
			Sounds.play(player.camera, "bowling_bar_sip", Vector3(0, -0.1, -0.3), -10.0, 0.85)
			BarDrinks.raise(item)
			if item.data.left <= 0.0:
				item.title = "Empty bottle"
				item.verb = ""
		Hands.of(player).describe()
	return item
