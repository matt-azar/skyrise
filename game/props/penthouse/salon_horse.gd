extends Prop
## The bronze horse between the middle windows. It will wear a hat.

const HAT := "hat"

var _hat: Held
var _handle: Interactable
var _rest: Node3D


func _ready() -> void:
	_rest = pivot(Vector3(0, 1.82, -0.02))
	_rest.rotation = Vector3(0.25, PI, 0.12)
	_handle = handle("Pat the horse", Vector3(0.36, 0.7, 0.6), Vector3(0, 1.5, 0.08), _use)
	words("NOBODY'S MARE", 0.034, Vector3(0, 0.13, 0.273), Color("c8a058"), "deco")


func _use(player: Player) -> void:
	if _hat != null:
		_rest.remove_child(_hat)
		Hands.of(player).take(_hat)
		_hat = null
	elif Hands.has(self, HAT):
		_hat = Hands.of(player).give()
		if _hat.verb == "Take off": # Off the player's head first.
			_hat.on_use.call(player)
		_rest.add_child(_hat)
		_hat.transform = Transform3D.IDENTITY
		Captions.say(self, "It suits the horse better.")
	else:
		sound("step_soft_1", Vector3(0, 1.5, 0), -14.0, 1.2)
		Captions.say(self, "Cold, and very well polished.")


func _process(_delta: float) -> void:
	_handle.prompt = "Take the hat" if _hat != null else "Put the hat on the horse" if Hands.has(self, HAT) else "Pat the horse"
