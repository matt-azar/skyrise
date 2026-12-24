extends Prop
## Clean towels on the shelf, and the chute for used ones.

const SLOT := Vector3(0.56, 1.5, -0.2)

var _flap: Node3D
var _handle: Interactable


func _ready() -> void:
	var made := BowlingAssembly.new()
	made.text("TOWELS", 0.13, Vector3(-0.36, 2.2, -0.224), GymClub.GREEN, "round")
	made.text("USED", 0.06, SLOT + Vector3(0, 0.2, -0.002), GymClub.INK, "bold")
	made.text("Clean", 0.05, Vector3(-0.36, 0.7, 0.2325), GymClub.INK, "bold")
	part(made.build(), Vector3.ZERO)
	box(Vector3(0.33, 0.27, 0.004), SLOT + Vector3(0, 0, 0.006), "#0a0b0e r0.9")
	_flap = pivot(SLOT + Vector3(0, 0.135, 0.012))
	rounded(Vector3(0.33, 0.27, 0.01), 0.004, Vector3(0, -0.135, 0), "#b9bdc2 r0.3 m0.5", _flap)
	words("PUSH", 0.05, Vector3(0, -0.135, 0.006), Color("1c2b4a"), "bold", _flap)
	handle("Take a towel", Vector3(0.88, 0.7, 0.36), Vector3(-0.36, 1.62, -0.02), _take)
	_handle = handle("Push the flap", Vector3(0.42, 0.5, 0.08), SLOT + Vector3(0, 0, 0.03), _drop)


func _take(player: Player) -> void:
	sound("rustle", Vector3(-0.36, 1.5, 0), -12.0, 1.2)
	var towel := Held.new(&"gym_towel", "Towel", Vector3(0.26, 0.06, 0.28))
	towel.pose = Transform3D(Basis(Vector3.UP, 0.2), Vector3(0.2, -0.34, -0.52))
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.26, 0.05, 0.28), 0.022, Vector3(0, 0.026, 0), "#f4f1e8 r0.95")
	made.box(Vector3(0.262, 0.012, 0.03), Vector3(0, 0.026, 0.05), GymClub.GREEN)
	made.rounded(Vector3(0.25, 0.012, 0.27), 0.005, Vector3(0, 0.052, 0), "#f4f1e8 r0.95")
	made.box(Vector3(0.252, 0.0006, 0.022), Vector3(0, 0.0584, 0.05), GymClub.GREEN)
	part(made.build(), Vector3.ZERO, towel)
	towel.verb = "Dry your face"
	towel.on_use = func(by: Player) -> void:
		Sounds.play(by, "rustle", Vector3(0, 1.6, 0), -10.0, 0.9)
		var up := by.create_tween().set_trans(Tween.TRANS_SINE)
		up.tween_property(towel, "pose:origin", Vector3(0, -0.16, -0.3), 0.25)
		up.tween_property(towel, "pose:origin", Vector3(0.2, -0.34, -0.52), 0.35).set_delay(0.3)
	Hands.of(player).take(towel)


func _drop(player: Player) -> void:
	var swing := create_tween().set_trans(Tween.TRANS_SINE)
	swing.tween_property(_flap, "rotation:x", 0.9, 0.12)
	swing.tween_property(_flap, "rotation:x", -0.12, 0.25)
	swing.tween_property(_flap, "rotation:x", 0.0, 0.15)
	var held := Hands.of(player).item
	if held == null:
		sound("click", SLOT, -8.0, 0.6)
		return
	if not String(held.id).contains("towel"):
		sound("click", SLOT, -8.0, 0.6)
		Captions.say(self, "Only towels. You know who you are.")
		return
	Hands.of(player).discard()
	sound("gym_reception_chute", SLOT, -4.0)
