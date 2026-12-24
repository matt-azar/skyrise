class_name LullDeskCoffee
extends Prop
## Coffee on an electric ring. It never runs out, and it never gets better.

const POT := Vector3(-0.1, 0.041, 0)
const CUP := Vector3(0.06, 0.012, 0.05)
const REMARKS: Array[String] = ["Hot. Strong enough to hold the pencil up.", "It has been on since Tuesday. It doesn’t say which.", "Your hum goes up a third.", "You could write a whole tune now, or a very small, very fast part of one."]

var level := 0.0
var cups := 0

var _pot: Node3D
var _coffee: MeshInstance3D
var _cup: Node3D
var _busy := false
var _drink: Interactable


func _ready() -> void:
	remember()
	_pot = pivot(POT)
	const STEEL := "#c9c8c4 r0.2 m1"
	lathe([Vector2(0.055, 0), Vector2(0.062, 0.008), Vector2(0.05, 0.12), Vector2(0.044, 0.15), Vector2(0.046, 0.156), Vector2(0.02, 0.172), Vector2(0.008, 0.176), Vector2(0, 0.176)], Vector3.ZERO, STEEL, _pot)
	ball(0.012, Vector3(0, 0.186, 0), "#c9d6d8 r0.05 a0.5", _pot)
	tube([Vector3(0.052, 0.06, 0), Vector3(0.075, 0.09, 0), Vector3(0.086, 0.138, 0)], 0.009, STEEL, _pot)
	tube([Vector3(-0.046, 0.14, 0), Vector3(-0.088, 0.136, 0), Vector3(-0.092, 0.07, 0), Vector3(-0.056, 0.036, 0)], 0.007, "#141a2e r0.25", _pot)
	_cup = pivot(CUP)
	lathe([Vector2(0.028, 0), Vector2(0.034, 0.012), Vector2(0.04, 0.07), Vector2(0.037, 0.07), Vector2(0.03, 0.01), Vector2(0, 0.008)], Vector3.ZERO, "#e6dabd r0.25", _cup)
	tube([Vector3(0.038, 0.058, 0), Vector3(0.058, 0.054, 0), Vector3(0.056, 0.026, 0), Vector3(0.035, 0.02, 0)], 0.004, "#e6dabd r0.25", _cup)
	_coffee = cylinder(0.034, 0.002, Vector3(0, 0.01, 0), "#24130a r0.1", _cup)
	handle("Pour some coffee", Vector3(0.17, 0.2, 0.13), POT + Vector3(0, 0.09, 0), _pour)
	_drink = handle("Drink the coffee", Vector3(0.1, 0.09, 0.1), CUP + Vector3(0, 0.035, 0), _sip)
	_show()


func capture() -> Variant:
	return {"level": level, "cups": cups}


func restore(state: Variant) -> void:
	level = float((state as Dictionary).get("level", 0.0))
	cups = int((state as Dictionary).get("cups", 0))
	_show()


func _show() -> void:
	_coffee.visible = level > 0.0
	_coffee.position.y = 0.012 + 0.05 * level
	_coffee.scale = Vector3.ONE * lerpf(0.88, 1.05, level)
	_drink.enabled = level > 0.0


func _pour(_by: Player) -> void:
	if _busy:
		return
	if level > 0.9:
		Captions.say(self, "It’s full. So is the table, nearly.")
		return
	_busy = true
	var tween := create_tween()
	tween.tween_property(_pot, "position", CUP + Vector3(-0.12, 0.09, 0), 0.4).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(_pot, "rotation:z", -0.75, 0.6)
	tween.tween_callback(func() -> void: sound("jazz_desk_pour", CUP, -8.0))
	tween.tween_method(func(now: float) -> void:
		level = now
		_show(), level, 1.0, 1.3)
	tween.tween_property(_pot, "position", POT, 0.5).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(_pot, "rotation:z", 0.0, 0.4)
	tween.tween_callback(func() -> void: _busy = false)


func _sip(_by: Player) -> void:
	if _busy or level <= 0.0:
		return
	_busy = true
	var tween := create_tween()
	tween.tween_property(_cup, "position", CUP + Vector3(0, 0.24, 0.16), 0.35).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(_cup, "rotation:x", -0.35, 0.35)
	tween.tween_callback(func() -> void:
		sound("jazz_desk_sip", CUP, -8.0)
		level = maxf(level - 0.34, 0.0)
		if level < 0.05:
			level = 0.0
			Captions.say(self, REMARKS[cups % REMARKS.size()])
			cups += 1
		_show())
	tween.tween_interval(0.5)
	tween.tween_property(_cup, "position", CUP, 0.35).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(_cup, "rotation:x", 0.0, 0.3)
	tween.tween_callback(func() -> void: _busy = false)
