extends Prop
## The colonel's coat and hat.

const THINGS := "res://art/models/lab_things/lab_things.glb"

var _coat: Node3D
var _hat: Node3D
var _is_on := false
var _hat_use: Interactable


func _ready() -> void:
	_coat = pivot(Vector3(0.06, 1.55, 0.13))
	MadeModel.add(_coat, THINGS, "coat_officer", Vector3(-0.04, 0.03, 0.0), Vector3(0, 6, 0))
	_hat = pivot(Vector3(0, 1.695, 0.0))
	MadeModel.add(_hat, THINGS, "cap", Vector3(0, 0.012, 0), Vector3(0, 12, 0))
	handle("Look in the pocket", Vector3(0.36, 0.9, 0.3), Vector3(0.12, 1.05, 0.12), func(_player: Player) -> void:
		sound("page", Vector3(0.1, 1, 0.1), -14.0, 0.7)
		create_tween().tween_property(_coat, "rotation:z", 0.0, 0.9).from(0.06).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		Captions.say(self, "A bus ticket to New York, dated July 20, 1947.")).name = "Pocket"
	_hat_use = handle("Take the hat", Vector3(0.32, 0.16, 0.32), Vector3(0, 1.75, 0), func(player: Player) -> void:
		if Hands.has(self, "lab_files_hat"):
			Hands.of(player).discard()
			_wear(false)
		elif not _is_on:
			var held := Held.new(&"lab_files_hat", "The colonel's hat", Vector3(0.3, 0.13, 0.3))
			MadeModel.add(held, THINGS, "cap")
			Hands.of(player).take(held)
			_wear(true)
		else:
			_wear(false)) # It was put down elsewhere, and is back on its peg.
	_hat_use.name = "Hat"
	Blocks.light_from_probes(self)


func _wear(on: bool) -> void:
	_is_on = on
	_hat.visible = not on
	_hat_use.prompt = "Hang up the hat" if on else "Take the hat"
