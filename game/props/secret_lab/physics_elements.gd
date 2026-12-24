extends Prop
## The periodic chart, and one square too many. Its weight is written on a slip that
## the staff could not settle on, and it follows Sample 9 next door.

const WIDE := 1.5
const SQUARE := Vector3(0.9, -0.33, 0.012)

var _weight: Label3D
var _slip: Node3D
var _lifted := false
var _power := 0.0


func _ready() -> void:
	LabPhysicsKit.panel(self, "periodic", WIDE, Vector3(0, 0, 0.012))
	_slip = pivot(SQUARE + Vector3(0, 0.11, 0)) # Taped along its top.
	var card := pivot(Vector3(0, -0.11, 0), _slip)
	box(Vector3(0.17, 0.2, 0.0012), Vector3.ZERO, "#efe9d6 r0.9", card)
	box(Vector3(0.09, 0.03, 0.0008), Vector3(0, 0.103, 0.001), "#d9c77a r0.4 a0.75", card).rotation.z = 0.05
	LabPhysicsKit.label(self, "?", 0.026, Vector3(-0.065, 0.075, 0.002), card, Color("25356b"), "hand")
	LabPhysicsKit.label(self, "S9", 0.085, Vector3(0, 0.02, 0.002), card, Color("25356b"), "hand")
	_weight = LabPhysicsKit.label(self, "", 0.03, Vector3(0, -0.055, 0.002), card, Color("25356b"), "hand")
	LabPhysicsKit.label(self, "(check again)", 0.017, Vector3(0, -0.083, 0.002), card, Color("a03028"), "hand")
	words("mostly polite", 0.026, SQUARE + Vector3(0, 0.0, -0.005), Color("a03028"), "hand") # Under the slip
	var reader := station("Look at the periodic chart", "[Space]  Lift the extra square      [Esc]  Step back", Vector3(WIDE, WIDE * 0.62, 0.05), Vector3.ZERO, Vector3(0.1, -0.02, 0.92), Vector3(0.1, -0.02, 0))
	reader.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and reader._armed:
			lift())
	var square := handle("Lift the extra square", Vector3(0.18, 0.22, 0.06), SQUARE + Vector3(0, 0, 0.01), func(_by: Player) -> void: lift())
	square.name = "Square"
	_write()
	FloorManager.when_complete(func() -> void:
		var annex := SecretLab.of(self)
		if annex != null:
			annex.news.connect(func(what: StringName, about: Dictionary) -> void:
				if what == &"sample":
					_power = float(about.get("power", 0.0))
					_write()))


func _write() -> void:
	_weight.text = "%.1f" % (300.0 * (1.0 - _power)) if _power < 0.985 else "0.0"


func lift() -> void:
	if _lifted:
		return
	_lifted = true
	sound("lab_physics_paper", SQUARE, -8.0)
	var move := create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(_slip, ^"rotation:x", -2.0, 0.5)
	move.tween_interval(1.6)
	move.tween_property(_slip, ^"rotation:x", 0.0, 0.5)
	move.tween_callback(func() -> void: _lifted = false)
