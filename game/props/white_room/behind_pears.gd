class_name WhiteRoomPears
extends Prop
## Crates of pears that are all the same pear, down to the way they lie.

const SAID: Array[String] = [
	"It tastes of pear, evenly, all the way through.",
	"The same bite as before.",
	"The same bite. You are sure of it now. The same bite.",
	"Whoever made this has read about pears.",
]

static var _pear: ArrayMesh


func _ready() -> void:
	var many := Node3D.new()
	add_child(many)
	for crate: Array in [[Vector3(0, 0.62, 0), 0.0], [Vector3(-0.72, 0.31, 0.06), 0.0], [Vector3(0.72, 0.31, -0.04), 0.0]]:
		for x: int in 5:
			for z: int in 4:
				part(pear(), (crate[0] as Vector3) + Vector3((x - 2) * 0.112, 0.17, (z - 1.5) * 0.105), many)
		handle("Take a pear", Vector3(0.62, 0.2, 0.46), (crate[0] as Vector3) + Vector3(0, 0.27, 0), func(player: Player) -> void:
			sound("rustle", Vector3(0, 0.9, 0), -18.0, 1.4)
			Hands.of(player).take(hold()))
	part(WhiteRoomKit.join(many), Vector3.ZERO)


## One pear, 11 centimeters tall, standing on its end.
static func pear() -> ArrayMesh:
	if _pear == null:
		var root := Node3D.new()
		var skin := MeshInstance3D.new()
		skin.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0.002), Vector2(0.016, 0), Vector2(0.033, 0.01), Vector2(0.0385, 0.028), Vector2(0.034, 0.048), Vector2(0.023, 0.066),
				Vector2(0.0175, 0.082), Vector2(0.0125, 0.091), Vector2(0.004, 0.093), Vector2(0, 0.0915)]), Blocks.material("#b4b858 r0.42"), 18)
		root.add_child(skin)
		var stem := MeshInstance3D.new()
		stem.mesh = Shapes.tube(PackedVector3Array([Vector3(0, 0.09, 0), Vector3(0.001, 0.1, 0), Vector3(0.006, 0.111, 0)]), 0.0018, Blocks.material("#5a4128 r0.8"), 6)
		root.add_child(stem)
		_pear = WhiteRoomKit.join(root)
	return _pear


static func hold() -> Held:
	var item := Held.new(&"pear", "Pear", Vector3(0.08, 0.11, 0.08))
	var shown := MeshInstance3D.new()
	shown.mesh = pear()
	item.add_child(shown)
	item.pose = Transform3D(Basis(Vector3.BACK, -0.12), Vector3(0.17, -0.24, -0.42))
	item.verb = "Eat"
	item.on_use = func(player: Player) -> void:
		var eaten := int(Facts.value("white_room_pears", 0))
		Facts.put("white_room_pears", eaten + 1)
		Sounds.play(player.camera, "bite", Vector3.ZERO, -8.0)
		Captions.say(player, SAID[mini(eaten, SAID.size() - 1)], 3.5)
		var room := WhiteRoom.of(player)
		if room != null:
			room.tell(&"ate", {"what": "pear"})
		Hands.of(player).discard()
	return item
