class_name SecurityVigilanceTester
extends Prop
## A lamp, a button and a clock. The lamp comes on when it likes, and the clock
## says how long it took anybody to notice.

enum Step { IDLE, WAITING, LIT }

## Milliseconds, or 0 before the first try.
var best := 0
var last := 0
var step := Step.IDLE

var _lamp: StandardMaterial3D
var _face: Label3D
var _best: Label3D
var _press: Interactable
var _left := 0.0
var _since := 0


func _ready() -> void:
	remember()
	_lamp = Blocks.paint("#6a5a34 r0.25").duplicate() as StandardMaterial3D
	_lamp.emission = Color("ffb030")
	_lamp.emission_energy_multiplier = 3.0
	var bulb := cylinder(0.075, 0.03, Vector3(0, 1.36, 0.14), "#6a5a34 r0.25")
	(bulb.mesh as CylinderMesh).material = _lamp
	bulb.rotation.x = PI / 2.0
	_face = words("- - -", 0.06, Vector3(0, 1.19, 0.137), Color("ffb84a"), "terminal")
	_best = words("", 0.028, Vector3(0, 1.115, 0.137), Color("e8e0c6"), "sign_light")
	var button := cylinder(0.05, 0.03, Vector3(0, 0.945, 0.24), "#a5402c r0.3")
	_press = handle("Test your vigilance", Vector3(0.4, 0.62, 0.4), Vector3(0, 1.2, 0.12), func(_player: Player) -> void:
		button.position.y = 0.935
		create_tween().tween_property(button, "position:y", 0.945, 0.12)
		push())
	set_process(false)
	_show()


func push() -> void:
	sound("security_training_button", Vector3(0, 0.95, 0.24), -4.0)
	match step:
		Step.IDLE:
			step = Step.WAITING
			_left = randf_range(1.6, 6.0)
			_press.prompt = "Press when the lamp lights"
			_face.text = ". . ."
			set_process(true)
		Step.WAITING:
			Captions.say(self, "Nothing had happened yet. The Warden would like to know what you saw.")
			_rest()
		Step.LIT:
			last = maxi(Time.get_ticks_msec() - _since, 1)
			best = last if best == 0 else mini(best, last)
			Captions.say(self, "Remarkable. You may have pressed it first." if last < 190 else "Awake." if last < 330 else "Awake, for a guard." if last < 700 else "The lamp was starting to worry.")
			_rest()


func _rest() -> void:
	step = Step.IDLE
	_press.prompt = "Test your vigilance"
	set_process(false)
	_show()


func _show() -> void:
	_lamp.emission_enabled = step == Step.LIT
	_face.text = "%.3f" % (last / 1000.0) if last > 0 else "- - -"
	_best.text = "BEST  %.3f" % (best / 1000.0) if best > 0 else "SECONDS"


func _process(delta: float) -> void:
	_left -= delta
	if step == Step.WAITING and _left <= 0.0:
		step = Step.LIT
		_left = 8.0
		_since = Time.get_ticks_msec()
		_lamp.emission_enabled = true
	elif step == Step.LIT and _left <= 0.0: # Nobody is there.
		last = 0
		_rest()


func capture() -> Dictionary:
	return {"best": best}


func restore(state: Dictionary) -> void:
	best = int(state.get("best", 0))
	_show()
