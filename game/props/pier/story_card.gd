class_name PierStoryCard
extends Held
## The rider's card, to carry around. F holds it up to the eyes.

const LOW := Transform3D(Basis(Vector3(0.96, 0.05, -0.27), Vector3(0.0, 0.98, 0.18), Vector3(0.27, -0.17, 0.95)), Vector3(0.2, -0.17, -0.38))
const NEAR := Transform3D(Basis.IDENTITY, Vector3(0, 0.0, -0.21))

var sheet := PierStoryCardSheet.new()


func _init() -> void:
	super(&"rider_card", "Rider's card", Vector3(0.1, 0.17, 0.02))
	verb = "Look closely"
	pose = LOW
	var back := MeshInstance3D.new()
	back.mesh = Blocks.box_mesh(Vector3(0.1, 0.17, 0.0008), "#c9b88e r0.9")
	back.position.z = -0.0008
	add_child(back)
	add_child(sheet)
	on_use = func(player: Player) -> void:
		var near := pose == LOW
		pose = NEAR if near else LOW
		transform = pose
		verb = "Lower it" if near else "Look closely"
		Hands.of(player).describe()
