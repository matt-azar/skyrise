class_name LabLifeHatch
extends LabLife
## The hatch in the habitat's glass. A dish put in its tray slides through, and
## comes back when Specimen 9 is done. The origin is on the floor under the glass,
## and the inside of the habitat is toward -Z.

const OUT := Vector3(0, 0.13, 0.27)
const IN := Vector3(0, 0.13, -0.43)

var is_in := false

var _tray: Node3D
var _dish: LabLifeDish
var _handle: Interactable


func _ready() -> void:
	_tray = pivot(OUT)
	rounded(Vector3(0.3, 0.014, 0.3), 0.005, Vector3(0, -0.007, 0), "#b9bcbd r0.35 m0.85", _tray)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.012, 0.035, 0.3), 0.004, Vector3(side * 0.15, 0.008, 0), "#b9bcbd r0.35 m0.85", _tray)
	rounded(Vector3(0.12, 0.018, 0.016), 0.006, Vector3(0, 0.01, 0.158), "#17130f r0.35", _tray)
	_handle = handle("Put the dish in the tray", Vector3(0.42, 0.62, 0.36), Vector3(0, 0.36, 0.26), _use)
	_handle.name = "Tray"
	words("DINNER", 0.05, Vector3(0, 0.617, 0.0505), INK, "sign")
	words("then a step back, please", 0.018, Vector3(0, 0.575, 0.0505), INK, "hand")


func dish() -> LabLifeDish:
	return _dish


func _use(player: Player) -> void:
	var held := Hands.carried(self)
	if held is LabLifeDish:
		if _dish != null:
			say("There is a dish in it already.")
			return
		if (held as LabLifeDish).foods.is_empty():
			say("An empty dish would only raise questions.")
			return
		_dish = Hands.of(player).give() as LabLifeDish
		_tray.add_child(_dish)
		_dish.transform = Transform3D.IDENTITY
		_slide(true)
		return
	if _dish == null:
		say("Dinner goes in here. The bench by the wall is for making it.")
		return
	if is_in:
		var guest := nine()
		if guest != null and guest.doing == LabLifeNine.Doing.EAT:
			say("It is sitting on it. Give it a moment.")
			return
		if guest != null:
			guest.take_back()
		_slide(false)
		return
	_hand_over(player)


func _hand_over(player: Player) -> void:
	_tray.remove_child(_dish)
	Hands.of(player).take(_dish)
	_dish = null
	_describe()


func _slide(now_in: bool) -> void:
	is_in = now_in
	noise("lab_life_tray", OUT, -5.0, 1.0, 1.0)
	_handle.prompt = "Wait"
	var tween := create_tween()
	tween.tween_property(_tray, ^"position", IN if now_in else OUT, 0.8).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		_describe()
		if is_in and nine() != null:
			nine().offer(_dish, _done))


func _describe() -> void:
	_handle.prompt = "Put the dish in the tray" if _dish == null else ("Pull the tray back" if is_in else "Take the dish")


func _done(what: StringName) -> void:
	if what == &"eaten":
		after(1.5, func() -> void:
			_dish.foods.clear()
			_dish.describe_food())
		after(6.5, func() -> void: _slide(false))
	else:
		after(1.6, func() -> void:
			if is_in and _dish != null:
				_slide(false))
