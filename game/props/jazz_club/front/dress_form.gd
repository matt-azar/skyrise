class_name LullFrontDressForm
extends Prop
## A dress form. Cloth can be pinned on it. Whenever nobody is looking it turns to face
## the shelves, as if there were something there.

const PLACES: Array[String] = ["It suits them.", "A little long in the hem. Then again, no feet.", "It turns out they had the figure for it."]

## The way it turns when unwatched, as its own angle.
@export var toward := -70.0

var dressed := -1 # Which cloth, or -1.
var quarters := 0

var _form: Node3D
var _gown: Node3D
var _handle: Interactable
var _turned := false


func _ready() -> void:
	remember()
	_form = pivot(Vector3.ZERO)
	var linen := "#d8c8a6 r0.95"
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0.83), Vector2(0.15, 0.83), Vector2(0.168, 0.86), Vector2(0.172, 0.93), Vector2(0.155, 1.02), Vector2(0.122, 1.12), Vector2(0.128, 1.2), Vector2(0.155, 1.3), Vector2(0.162, 1.36),
			Vector2(0.15, 1.43), Vector2(0.115, 1.475), Vector2(0.06, 1.495), Vector2(0.05, 1.54), Vector2(0.046, 1.56), Vector2(0, 1.565)]), Blocks.material(linen), 28, Vector2(1.06, 0.78)), Vector3.ZERO, _form)
	for side: float in [-1.0, 1.0]:
		part(Shapes.sphere(Vector3(0.12, 0.12, 0.09), Blocks.material(linen), 16), Vector3(side * 0.065, 1.325, 0.085), _form)
		part(Shapes.sphere(Vector3(0.07, 0.125, 0.1), Blocks.material(linen), 16), Vector3(side * 0.143, 1.385, 0), _form) # Where the arms end.
	cylinder(0.05, 0.02, Vector3(0, 1.57, 0), LullFront.WOOD, _form)
	ball(0.02, Vector3(0, 1.595, 0), LullFront.WOOD, _form)
	for i: int in 3: # Seams, and a tape measure around the neck.
		box(Vector3(0.0015, 0.5, 0.002), Vector3((i - 1) * 0.07, 1.1, 0.13 if i == 1 else 0.118), "#a08c66 r0.9", _form).rotation.x = -0.03
	tube([Vector3(-0.09, 1.16, 0.122), Vector3(-0.085, 1.34, 0.145), Vector3(-0.055, 1.48, 0.06), Vector3(0, 1.505, -0.055), Vector3(0.055, 1.48, 0.06), Vector3(0.085, 1.32, 0.145), Vector3(0.095, 1.02, 0.14)], 0.005, "#d9b04a r0.7", _form)
	LullFront.merge(_form)
	_gown = pivot(Vector3.ZERO, _form)
	_handle = handle("Turn the form", Vector3(0.42, 0.85, 0.4), Vector3(0, 1.2, 0), _use)
	var timer := Timer.new()
	timer.wait_time = 1.5
	timer.autostart = true
	timer.timeout.connect(_drift)
	add_child(timer)


func _process(_delta: float) -> void:
	var held := Hands.carried(self)
	_handle.prompt = "Pin on the " + String(LullFront.CLOTHS[int(held.data.cloth)][0]) if held != null and held.id == &"jazz_cloth" else "Unpin the cloth" if dressed >= 0 else "Turn the form"


func _use(player: Player) -> void:
	var held := Hands.carried(self)
	if held != null and held.id == &"jazz_cloth":
		var old := LullFront.cloth(self, dressed, quarters) if dressed >= 0 else null
		dressed = held.data.cloth
		quarters = held.data.quarters
		Hands.of(player).discard()
		if old != null:
			Hands.of(player).take(old)
		sound("jazz_front_fold", Vector3(0, 1.2, 0), -5.0)
		_dress()
		Captions.say(self, PLACES[quarters % PLACES.size()] if quarters > 3 else "Less than a yard. It makes a statement.")
	elif dressed >= 0:
		Hands.of(player).take(LullFront.cloth(self, dressed, quarters))
		dressed = -1
		sound("jazz_front_fold", Vector3(0, 1.2, 0), -5.0, 1.1)
		_dress()
	else:
		sound("creak", Vector3(0, 0.8, 0), -18.0, 1.5)
		_turned = false
		create_tween().tween_property(_form, "rotation:y", _form.rotation.y + PI / 2.0, 0.7).set_trans(Tween.TRANS_SINE)


## The more cloth, the longer the gown.
func _dress() -> void:
	for old: Node in _gown.get_children():
		_gown.remove_child(old)
		old.queue_free()
	if dressed < 0:
		return
	var paint: String = LullFront.CLOTHS[dressed][1]
	var hem := clampf(1.02 - quarters * 0.075, 0.12, 0.95)
	var flare := lerpf(0.19, 0.4, clampf(quarters / 12.0, 0.0, 1.0))
	part(Shapes.lathe(PackedVector2Array([Vector2(flare, hem), Vector2(lerpf(0.175, flare, 0.55), lerpf(hem, 0.95, 0.5)), Vector2(0.178, 0.95), Vector2(0.162, 1.02), Vector2(0.127, 1.12)]), Blocks.material(paint), 28, Vector2(1.06, 0.84)), Vector3.ZERO, _gown)
	for i: int in 9: # Folds.
		var angle := TAU * i / 9.0
		var way := Vector3(sin(angle) * 1.06, 0, cos(angle) * 0.84)
		tube([way * 0.13 + Vector3.UP * 1.1, way * 0.182 + Vector3.UP * 0.94, way * (flare + 0.004) + Vector3.UP * hem], 0.011, paint, _gown)
	tube([Vector3(-0.13, 1.12, 0.06), Vector3(-0.06, 1.3, 0.14), Vector3(0.07, 1.42, 0.1), Vector3(0.1, 1.475, 0.0), Vector3(0.05, 1.4, -0.1), Vector3(-0.08, 1.2, -0.1), Vector3(-0.13, 1.12, -0.04)], 0.032, paint, _gown)
	LullFront.merge(_gown)


func _drift() -> void:
	if _turned or dressed >= 0:
		return
	var club := Lull.of(self)
	if club != null and not club.is_watched(to_global(Vector3(0, 1.2, 0))) and LullFront.player_near(self, Vector3.ZERO, 12.0):
		_turned = true
		_form.rotation.y = deg_to_rad(toward)


func capture() -> Dictionary:
	return {"dressed": dressed, "quarters": quarters}


func restore(state: Dictionary) -> void:
	dressed = clampi(int(state.get("dressed", -1)), -1, LullFront.CLOTHS.size() - 1)
	quarters = int(state.get("quarters", 0))
	_dress()
