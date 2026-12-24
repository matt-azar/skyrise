extends Prop
## A holder for the relay baton. There are two on the track, half a lap apart, and
## one baton between them.

@export var has_baton := true

const TOP := Vector3(0, 0.99, 0)

var _baton: MeshInstance3D


static func _model() -> Mesh:
	var made := BowlingAssembly.new()
	made.cylinder(0.018, 0.29, Vector3(0, 0.145, 0), "#f2b632 r0.35")
	for y: float in [0.012, 0.278]:
		made.cylinder(0.0185, 0.02, Vector3(0, y, 0), "#1c2b4a r0.4")
	made.cylinder(0.0185, 0.05, Vector3(0, 0.145, 0), "#f1ece0 r0.4")
	return made.build()


func _ready() -> void:
	remember()
	_baton = part(_model(), TOP)
	_baton.visible = has_baton
	GymOffer.add(self, Vector3(0.24, 0.42, 0.24), TOP + Vector3(0, 0.1, 0), _ask, _use)


func capture() -> Variant:
	return has_baton


func restore(state: Variant) -> void:
	has_baton = bool(state)
	_baton.visible = has_baton


func _ask() -> String:
	if has_baton:
		return "Take the baton"
	return "Hand in the baton" if Hands.has(self, "gym_baton") else ""


func _use(player: Player) -> void:
	if has_baton:
		var held := Held.new(&"gym_baton", "Relay baton", Vector3(0.04, 0.29, 0.04))
		part(_model(), Vector3.ZERO, held)
		held.pose = Transform3D(Basis.from_euler(Vector3(-1.05, 0.25, 0.1)), Vector3(0.2, -0.24, -0.34))
		Hands.of(player).take(held)
	else:
		Hands.of(player).discard()
		if name.to_lower().contains("far"):
			Captions.say(self, "Handed over. Your legs may rest. The baton does not mind waiting.")
	has_baton = not has_baton
	_baton.visible = has_baton
	sound("gym_training_catch", TOP, -14.0, 1.5)
