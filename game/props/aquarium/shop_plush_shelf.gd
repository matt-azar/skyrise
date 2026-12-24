extends Prop
## Shelves of soft toys. There is always one of each left.

const ROWS: Array[Array] = [["whale", 0.12], ["ray", 0.56], ["octopus", 1.0], ["angler", 1.44]]
const ACROSS := 5
const SIZE := ShopPlush.SIZE

var _toys: Dictionary[String, MultiMesh] = {}


func _ready() -> void:
	for row: Array in ROWS:
		var kind: String = row[0]
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = ShopPlush.shape(kind)
		many.instance_count = ACROSS
		for i: int in ACROSS:
			# The last to go sits in the middle.
			var slot := posmod(ACROSS / 2 + (i + 1) / 2 * (1 if i % 2 == 0 else -1), ACROSS)
			var lean := sin(slot * 7.3 + float(row[1]) * 9.0)
			many.set_instance_transform(i, ShopKit.place(Vector3((slot - 2) * 0.36 + lean * 0.008, float(row[1]) + 0.002, 0.01 + lean * 0.015), Vector3(0, lean * 0.32, 0), SIZE * (1.0 + 0.05 * cos(slot * 3.1))))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		add_child(node)
		_toys[kind] = many
		handle("Take a " + ShopPlush.KINDS[kind].to_lower(), Vector3(1.86, 0.3, 0.38), Vector3(0, float(row[1]) + 0.17, 0.02), _take.bind(kind))
	words("SOFT ANIMALS", 0.05, Vector3(0, 1.825, 0.235), Color("d9b46a"), "deco")
	ShopKit.hide_far(self)


func _take(player: Player, kind: String) -> void:
	var many := _toys[kind]
	var left := many.visible_instance_count if many.visible_instance_count >= 0 else ACROSS
	if left > 1:
		many.visible_instance_count = left - 1
	else:
		Captions.say(self, "There is one left.")
	sound("page", Vector3(0, 1.0, 0.2), -16.0, 0.6)
	Hands.of(player).take(ShopPlush.new(kind))
