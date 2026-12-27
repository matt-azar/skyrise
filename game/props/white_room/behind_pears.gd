class_name WhiteRoomPears
extends Prop
## Crates of pears that are all the same pear, down to the way they lie.


func _ready() -> void:
	var places: Array[Transform3D] = []
	for crate: Vector3 in [Vector3(0, 0.62, 0), Vector3(-0.72, 0.31, 0.06), Vector3(0.72, 0.31, -0.04)]:
		for x: int in 5:
			for z: int in 4:
				places.append(Transform3D(Basis.IDENTITY, crate + Vector3((x - 2) * 0.112, 0.17, (z - 1.5) * 0.105)))
		handle("Take a pear", Vector3(0.62, 0.2, 0.46), crate + Vector3(0, 0.27, 0), func(player: Player) -> void:
			sound("rustle", Vector3(0, 0.9, 0), -18.0, 1.4)
			Hands.of(player).take(hold()))
	var many := MultiMeshInstance3D.new()
	many.multimesh = MultiMesh.new()
	many.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	many.multimesh.mesh = WhiteRoomMeshes.made("pear_far") # A hundred and twenty lie here.
	many.multimesh.instance_count = places.size()
	for i: int in places.size():
		many.multimesh.set_instance_transform(i, places[i])
	many.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(many)


## One pear, 11 centimeters tall, standing on its end.
static func pear() -> Mesh:
	return WhiteRoomMeshes.made("pear")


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
		Captions.say(player, "It tastes like a pear.", 3.5)
		var room := WhiteRoom.of(player)
		if room != null:
			room.tell(&"ate", {"what": "pear"})
		Hands.of(player).discard()
	return item
