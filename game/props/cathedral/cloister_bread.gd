extends Prop
## Bread for the table, and for the birds in the cloister.

const GARDEN := Rect2(-20, -15, 7.7, 16.3)


func _ready() -> void:
	handle("Take a loaf", Vector3(1.15, 0.36, 0.34), Vector3(0, 0.68, 0.29), _take)
	var next := [0]
	handle("Look in the crocks", Vector3(1.15, 0.32, 0.34), Vector3(0, 1.42, 0.29), func(_player: Player) -> void:
		Captions.say(self, ["Flour. Salt. A tin marked “Not biscuits.”", "Biscuits."][next[0] % 2])
		next[0] += 1)


func _take(player: Player) -> void:
	if Hands.has(self, "cathedral_loaf"):
		Hands.of(player).discard()
		return
	var loaf := Held.new(&"cathedral_loaf", "Loaf", Vector3(0.22, 0.12, 0.18))
	loaf.verb = "Break off some"
	loaf.data = {"left": 5}
	loaf.pose = Transform3D(Basis.from_euler(Vector3(0.2, 0.4, 0)), Vector3(0.2, -0.27, -0.48))
	var made := BowlingAssembly.new()
	made.ball(Vector3(0.21, 0.12, 0.17), Vector3(0, 0.06, 0), "#a06a34 r0.85")
	for i: int in 3:
		made.box(Vector3(0.1, 0.008, 0.012), Vector3(0, 0.116, -0.035 + i * 0.035), "#d8b27a r0.9", Vector3(0, 20, 0))
	var body := MeshInstance3D.new()
	body.mesh = made.build()
	loaf.add_child(body)
	loaf.on_use = _break
	Hands.of(player).take(loaf)
	sound("bite", Vector3(0, 0.7, 0.2), -20.0, 0.7)


static func _break(player: Player) -> void:
	var loaf := Hands.of(player).item
	var left := int(loaf.data["left"]) - 1
	loaf.data["left"] = left
	var at := player.global_position
	var birds := player.get_tree().get_first_node_in_group(&"cathedral_birds") as CathedralCloisterBirds
	if birds != null and GARDEN.has_point(Vector2(at.x, at.z)) and absf(at.y - birds.global_position.y) < 1.0:
		Sounds.play(player.camera, "crunch", Vector3(0, -0.3, -0.5), -16.0)
		birds.feed(at + Basis(Vector3.UP, player.yaw) * Vector3(0, 0, -1.7))
		Captions.say(player, "You scatter some crumbs, and keep still.")
	else:
		Sounds.play(player.camera, "bite", Vector3(0, -0.2, -0.3), -12.0)
		Captions.say(player, ["Good bread. It could do with some of the bees’ work.", "Chewy. Made by someone who was thinking."][left % 2])
	if left <= 0:
		Hands.of(player).discard()
	else:
		(loaf.get_child(0) as Node3D).scale.x = 0.4 + 0.12 * left
