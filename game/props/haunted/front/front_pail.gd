class_name HauntedFrontPail
extends HauntedProp
## Joe's lunch pail, packed on a Friday in 1927. The sandwich is still fresh.

const BITES: Array[String] = ["Ham and mustard. The bread is soft.", "You feel you should leave some for Joe.", "Joe's initials are on the crust. You have eaten the J."]

var is_open := false
var bites := 0

var _lid: Node3D
var _use: Interactable
var _food: Node3D
var _eat: Interactable


func _ready() -> void:
	remember()
	var tin := "#3a4a44 r0.45 m0.6"
	_lid = pivot(Vector3(0, 0.13, -0.075))
	var vault := PackedVector2Array([Vector2(-0.075, 0)])
	for i: int in 11:
		vault.append(Vector2(-cos(PI * i / 10.0) * 0.075, sin(PI * i / 10.0) * 0.07))
	vault.append(Vector2(0.075, 0))
	var top := part(HauntedShapes.prism(vault, 0.27, Blocks.material(tin)), Vector3(0, 0, 0.075), _lid)
	top.rotation.y = PI / 2.0
	tube([Vector3(-0.05, 0.068, 0.075), Vector3(-0.045, 0.1, 0.075), Vector3(0.045, 0.1, 0.075), Vector3(0.05, 0.068, 0.075)], 0.005, "haunted_iron", _lid)
	_food = pivot(Vector3(-0.03, 0.1, 0))
	for i: int in 2:
		rounded(Vector3(0.11, 0.018, 0.1), 0.007, Vector3(0, 0.012 + i * 0.03, 0), "#c89a5c r0.9", _food)
	box(Vector3(0.112, 0.01, 0.104), Vector3(0, 0.026, 0), "#b8584a r0.7", _food)
	_eat = handle("Have a bite", Vector3(0.14, 0.09, 0.13), Vector3(-0.03, 0.13, 0), _bite)
	_use = handle("", Vector3(0.3, 0.2, 0.17), Vector3(0, 0.12, 0), func(_by: Player) -> void: set_open(not is_open))
	set_open(false, true)
	HauntedHouse.behind_back(self, 20.0, Vector3(0, 0.1, 0), func() -> void:
		if bites >= BITES.size():
			bites = 0
			_show_food()
			set_open(is_open, true))


func set_open(now: bool, instant := false) -> void:
	is_open = now
	_use.prompt = "Shut the lunch pail" if now else "Open the lunch pail"
	_use.position = Vector3(0, 0.06, 0) if now else Vector3(0, 0.12, 0)
	(_use.get_child(0) as CollisionShape3D).shape.set("size", Vector3(0.3, 0.12, 0.19) if now else Vector3(0.3, 0.24, 0.17))
	_eat.enabled = now and bites < BITES.size()
	_eat.collision_layer = Interactable.LAYER if _eat.enabled else 0
	if instant:
		_lid.rotation.x = -1.9 if now else 0.0
		return
	sound("lid", Vector3(0, 0.1, 0), -10.0)
	create_tween().tween_property(_lid, ^"rotation:x", -1.9 if now else 0.0, 0.3)


func capture() -> Variant:
	return {"open": is_open, "bites": bites}


func restore(state: Variant) -> void:
	bites = int(state.bites)
	_show_food()
	set_open(state.open, true)


func _bite(_by: Player) -> void:
	Captions.say(self, BITES[bites])
	sound("bite", Vector3(0, 0.1, 0), -6.0)
	bites += 1
	_show_food()
	if bites >= BITES.size(): # There is a new one the next time nobody is looking.
		set_open(true, true)


func _show_food() -> void:
	_food.scale.x = 1.0 - bites / float(BITES.size()) * 0.72
	_food.visible = bites < BITES.size()
