class_name HauntedSaucer
extends Prop
## The cat's saucer. Fill it from the icebox, and look away.

var full := false
var suppers := 0

var _milk: MeshInstance3D
var _prints: Array[Node3D] = []
var _handle: Interactable
var _purr: AudioStreamPlayer3D
var _wait := 0.0


func _ready() -> void:
	remember()
	_milk = cylinder(0.07, 0.003, Vector3(0, 0.0135, 0), "#e8e4d8 r0.15")
	_handle = handle("", Vector3(0.26, 0.12, 0.26), Vector3(0, 0.04, 0), _use)
	_purr = loop("loop_hotel_purr", Vector3(0, 0.15, 0.1), -14.0, 6.0)
	for i: int in 12: # Paw prints in milk, going off toward the shelves.
		var print_ := pivot(Vector3(-0.12 - 0.11 * i, 0.002, 0.05 * (1 if i % 2 else -1) + 0.012 * i))
		print_.rotation.y = PI / 2.0
		part(HauntedShapes.sphere(Vector3(0.026, 0.002, 0.022), Blocks.material("#c8c4b8 r0.3"), 8), Vector3.ZERO, print_)
		for toe: int in 4:
			part(HauntedShapes.sphere(Vector3(0.01, 0.002, 0.012), Blocks.material("#c8c4b8 r0.3"), 6), Vector3(-0.015 + 0.01 * toe, 0, 0.018 - 0.004 * absf(toe - 1.5)), print_)
		_prints.append(print_)
	HauntedHouse.behind_back(self, 5.0, Vector3(0, 0.03, 0), _drink)
	_show()


func capture() -> Variant:
	return {"full": full, "suppers": suppers}


func restore(state: Variant) -> void:
	full = (state as Dictionary).full
	suppers = int(state.suppers)
	_show()


func _use(_by: Player) -> void:
	if full:
		Captions.say(self, "Milk, untouched. It won't come while you look.")
		return
	if not Hands.has(self, "milk"):
		Captions.say(self, "Licked clean. There is milk in the icebox." if suppers == 0 else "Licked clean again. Good.")
		return
	full = true
	sound("hotel_pour", Vector3.ZERO, -14.0, 1.4)
	_show()


func _drink() -> void:
	if not full:
		return
	full = false
	suppers += 1
	_show()
	_purr.play()
	create_tween().tween_callback(_purr.stop).set_delay(14.0)
	sound("hotel_cat_bell", Vector3(-0.8, 0.1, 0), -20.0)


func _show() -> void:
	_milk.visible = full
	_handle.prompt = "The cat's saucer" if full or not suppers else "The cat's empty saucer"
	for i: int in _prints.size():
		_prints[i].visible = not full and suppers > 0


func _process(_delta: float) -> void:
	if not full and Hands.has(self, "milk"):
		_handle.prompt = "Pour some milk"
	elif not full:
		_handle.prompt = "The cat's saucer"
