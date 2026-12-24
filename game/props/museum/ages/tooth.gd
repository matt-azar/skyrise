extends Prop
## The tooth everybody is allowed to touch, and the counter that knows it.

const LINES: Array[String] = [
	"Cold, and heavier than it looks.", "The edge is still serrated. It drew no blood. It could.",
	"One side is smoother. That is the side people touch.", "It belonged to a shark longer than a city bus.",
	"The museum has never once had to sharpen it.",
]

var touches := 412907

var _tooth: Node3D
var _count: Label3D
var _said := 0


func _ready() -> void:
	remember()
	_tooth = pivot(Vector3(0, 1.0, 0))
	var model := (load("res://art/models/museum_megalodon/museum_megalodon.gltf") as PackedScene).instantiate() as Node3D
	model.position.y = 0.035
	model.scale = Vector3.ONE * 1.25
	_tooth.add_child(model)
	Blocks.light_from_probes(_tooth)
	_count = words("", 0.034, Vector3(0, 0.836, 0.232), Color("e6dcc0"), "typed")
	_show()
	handle("Touch the tooth", Vector3(0.22, 0.26, 0.16), Vector3(0, 1.12, 0.02), _touch)


func capture() -> Dictionary:
	return {"touches": touches}


func restore(state: Dictionary) -> void:
	touches = int(state.get("touches", touches))
	_show()


func _touch(_player: Player) -> void:
	touches += 1
	_show()
	sound("museum_ages_counter", Vector3(0, 0.84, 0.2), -8.0)
	var tween := create_tween()
	tween.tween_property(_tooth, "rotation:x", -0.05, 0.12)
	tween.tween_property(_tooth, "rotation:x", 0.0, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	Captions.say(self, LINES[_said % LINES.size()])
	_said += 1
	fact("museum/tooth")


func _show() -> void:
	_count.text = "%07d" % touches
