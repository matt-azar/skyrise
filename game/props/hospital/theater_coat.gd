extends Prop
## Dr. Hale's frock coat and hat on their hooks.

const POCKETS := [
	"A handkerchief.",
	"A list in pencil: chalk, lime, plates, candles.",
	"Two peppermints.",
	"A train ticket to Albany, not used.",
	"A note: \"Supper is in the oven. C.\"",
]
const CLOTHES := "res://art/models/hospital_clothes/hospital_clothes.glb"
const HATS := "res://art/models/white_room_hats/white_room_hats.gltf"

var found := 0

var _coat: Node3D
var _hat: Node3D


func _ready() -> void:
	remember()
	_coat = pivot(Vector3(-0.12, 0.04, 0.09))
	MadeModel.add(_coat, CLOTHES, "coat_frock", Vector3(0, 0, 0.03), Vector3(0, 5, 0), 1.02)
	_hat = pivot(Vector3(0.25, 0.05, 0.14))
	MadeModel.add(_hat, HATS, "Silk", Vector3.ZERO, Vector3.ZERO, 0.92)
	_hat.rotation.x = 1.15
	handle("Look in the pockets", Vector3(0.5, 0.8, 0.28), Vector3(-0.12, -0.5, 0.12), func(_by: Player) -> void:
		sound("hospital_theater_rustle", Vector3(0, -0.5, 0.1), -14.0, 1.2)
		Captions.say(self, POCKETS[found % POCKETS.size()])
		found += 1)
	handle("Tip the hat", Vector3(0.26, 0.28, 0.24), Vector3(0.26, 0.08, 0.14), func(_by: Player) -> void:
		sound("hospital_theater_rustle", Vector3(0.25, 0.1, 0.1), -20.0, 1.5)
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(_hat, ^"rotation:x", 0.75, 0.3)
		tween.tween_property(_hat, ^"rotation:x", 1.15, 0.5))


func capture() -> Variant:
	return found


func restore(state: Variant) -> void:
	found = int(state)
