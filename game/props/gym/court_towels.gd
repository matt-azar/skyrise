extends Prop
## Folded towels on a cart, and a hamper for the used ones.

const Pieces := preload("res://game/props/mall/pieces.gd")
const HIGH := 6

var _towels: Array[MeshInstance3D] = []


func _ready() -> void:
	for i: int in HIGH:
		var towel := part(Pieces.of("gym_towels", "Orange" if i % 3 != 1 else "AllOrange"), Vector3(-0.2, 0.911 + i * 0.0515, 0.0))
		towel.rotation.y = sin(i * 2.3) * 0.05
		_towels.append(towel)
	handle("Take a towel", Vector3(0.38, 0.4, 0.3), Vector3(-0.2, 1.05, 0), _take)
	handle("Drop a towel in", Vector3(0.36, 0.3, 0.34), Vector3(0.22, 0.86, 0), func(player: Player) -> void:
		if Hands.has(self, "towel"):
			Hands.of(player).discard()
			sound("rustle", Vector3(0.22, 0.7, 0), -8.0, 0.7)
		else:
			Captions.say(self, "Used towels only.", 2.0))


func _take(player: Player) -> void:
	sound("rustle", Vector3(-0.2, 1.1, 0), -10.0)
	var held := Held.new(&"towel", "Towel", Vector3(0.34, 0.06, 0.24))
	held.verb = "Wipe your face"
	held.pose = Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0.2, -0.36, -0.5))
	var cloth := MeshInstance3D.new()
	cloth.mesh = Pieces.of("gym_towels", "Orange")
	cloth.position.y = 0.005
	held.add_child(cloth)
	held.on_use = func(by: Player) -> void:
		Sounds.play(by.camera, "rustle", Vector3(0, 0, -0.2), -8.0, 0.8)
		var wipe := held.create_tween()
		wipe.tween_property(cloth, "position", Vector3(-0.2, 0.3, 0.2), 0.3)
		wipe.tween_property(cloth, "position", Vector3(-0.12, 0.36, 0.2), 0.25)
		wipe.tween_property(cloth, "position", Vector3(0, 0.005, 0), 0.3)
	Hands.of(player).take(held)
