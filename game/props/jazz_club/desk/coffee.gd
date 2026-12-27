class_name LullDeskCoffee
extends Prop
## Coffee on an electric ring.

const THINGS := "res://art/models/evening_things/evening_things.glb"
const POT := Vector3(-0.1, 0.041, 0)
const CUP := Vector3(0.06, 0.012, 0.05)

var level := 0.0

var _pot: Node3D
var _coffee: MeshInstance3D
var _cup: Node3D
var _busy := false
var _drink: Interactable


func _ready() -> void:
	remember()
	_pot = pivot(POT)
	MadeModel.add(_pot, THINGS, "pot_blue", Vector3.ZERO, Vector3(0, 180, 0), 0.92)
	_cup = pivot(CUP)
	MadeModel.add(_cup, THINGS, "mug", Vector3.ZERO, Vector3.ZERO, 0.95)
	_coffee = cylinder(0.034, 0.002, Vector3(0, 0.01, 0), "#24130a r0.1", _cup)
	handle("Pour some coffee", Vector3(0.17, 0.2, 0.13), POT + Vector3(0, 0.09, 0), _pour)
	_drink = handle("Drink the coffee", Vector3(0.1, 0.09, 0.1), CUP + Vector3(0, 0.035, 0), _sip)
	_show()


func capture() -> Variant:
	return {"level": level}


func restore(state: Variant) -> void:
	level = float((state as Dictionary).get("level", 0.0))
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
		Captions.say(self, "The cup is full.")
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
		_show())
	tween.tween_interval(0.5)
	tween.tween_property(_cup, "position", CUP, 0.35).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(_cup, "rotation:x", 0.0, 0.3)
	tween.tween_callback(func() -> void: _busy = false)
