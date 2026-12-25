extends RefCounted
## The plush animals of Tumblewick's. Each stands 0.3 m tall, facing +Z.

const Pieces := preload("res://game/props/mall/pieces.gd")

const KINDS: Array[String] = ["bear", "rabbit", "penguin", "yeti", "octopus", "pig"]
const SQUEEZED: Dictionary[String, Array] = {
	"bear": ["It squeaks.", "The name tag says Gerald."],
	"rabbit": ["It squeaks.", "The ears have wire in them."],
	"penguin": ["It squeaks.", "The tie is sewn on."],
	"yeti": ["It squeaks.", "It smells of cedar."],
	"octopus": ["It squeaks.", "One arm has been sewn back on."],
	"pig": ["It squeaks.", "The nose is worn flat."],
}

static func mesh(kind: String) -> Mesh:
	return Pieces.of("mall_plush", kind)


static func held(kind: String) -> Held:
	var item := Held.new(StringName("plush:" + kind), "Plush " + kind, Vector3(0.18, 0.28, 0.16))
	item.pose = Transform3D(Basis(Vector3.UP, -0.35), Vector3(0.2, -0.42, -0.55))
	item.mass = 0.15
	var model := MeshInstance3D.new()
	model.mesh = mesh(kind)
	item.add_child(model)
	item.verb = "Squeeze"
	item.on_use = func(player: Player) -> void:
		Sounds.play(player.camera, "mall_toys_squeak", Vector3(0, -0.2, -0.4), -12.0, 0.75 + 0.12 * KINDS.find(kind))
		var tween := item.create_tween()
		tween.tween_property(model, "scale", Vector3(1.15, 0.75, 1.15), 0.09)
		tween.tween_property(model, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK)
		Captions.say(player, SQUEEZED[kind].pick_random())
	return item
