class_name LullCellarSaucer
extends Prop
## The cat's saucer, where the furnace keeps the floor warm, and a bottle of milk to fill
## it from. It empties when nobody is looking.

const WAIT := 14.0

var full := false
var licked := 0

var _milk: MeshInstance3D
var _bottle: Node3D
var _prints: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var dish := BowlingAssembly.new()
	dish.lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.05, 0.006), Vector2(0.082, 0.022), Vector2(0.085, 0.024), Vector2(0.082, 0.025)], Vector3.ZERO, "#e8e2d2 r0.2", Vector3.ZERO, 24)
	dish.lathe([Vector2(0.082, 0.025), Vector2(0.05, 0.01), Vector2(0, 0.008)], Vector3.ZERO, "#efe9da r0.2", Vector3.ZERO, 24)
	dish.lathe([Vector2(0.0815, 0.0255), Vector2(0.0775, 0.0236)], Vector3.ZERO, "#27407a r0.25", Vector3.ZERO, 24)
	part(dish.build(), Vector3.ZERO)
	_milk = part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.066, 0), Vector2(0, 0.0004)]), Blocks.material("#f7f3e8 r0.15"), 24), Vector3(0, 0.0175, 0))
	_bottle = pivot(Vector3(0.26, 0, -0.12))
	var milk := BowlingAssembly.new()
	milk.lathe([Vector2(0, 0), Vector2(0.038, 0), Vector2(0.04, 0.006), Vector2(0.04, 0.12), Vector2(0.024, 0.17), Vector2(0.022, 0.2), Vector2(0.027, 0.206), Vector2(0.026, 0.222), Vector2(0, 0.222)], Vector3.ZERO, "#f2eee2 r0.08", Vector3.ZERO, 18)
	milk.cylinder(0.024, 0.004, Vector3(0, 0.224, 0), "#b8432c r0.7", Vector3.ZERO, 16)
	part(milk.build(), Vector3.ZERO, _bottle)
	_prints = pivot(Vector3.ZERO)
	var paws := BowlingAssembly.new()
	for i: int in 7: # Off toward the warm side of the furnace, and up the wall for one step.
		var at := Vector3(-0.17 - i * 0.12, 0.0012, 0.06 + (i % 2) * 0.05 - i * 0.02)
		paws.cylinder(0.012, 0.001, at, "#d9d4c8 r0.6", Vector3.ZERO, 9)
		for toe: int in 3:
			paws.cylinder(0.0052, 0.001, at + Vector3(-0.017, 0, (toe - 1) * 0.0115), "#d9d4c8 r0.6", Vector3.ZERO, 7)
	part(paws.build(), Vector3.ZERO, _prints)
	_handle = handle("", Vector3(0.52, 0.26, 0.34), Vector3(0.1, 0.12, -0.04), func(_by: Player) -> void: pour())
	_show()


func pour() -> void:
	if full:
		Captions.say(self, "Full to the line. Nobody drinks while they are watched.")
		return
	if licked > 0:
		Captions.say(self, "Clean as a plate. Same again, then." if licked == 1 else "She has never once said thank you.")
	full = true
	sound("hotel_pour", Vector3(0, 0.1, 0), -12.0, 1.2)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_bottle, ^"transform", Transform3D(Basis(Vector3.BACK, 1.75), Vector3(0.22, 0.13, 0.0)), 0.35)
	tween.tween_interval(0.8)
	tween.tween_property(_bottle, ^"transform", Transform3D(Basis.IDENTITY, Vector3(0.26, 0, -0.12)), 0.35)
	_show()
	_wait()


func _wait() -> void:
	await get_tree().create_timer(WAIT, false).timeout
	var club := Lull.of(self) if is_inside_tree() else null
	if club != null:
		club.when_unseen(self, Vector3(0, 0.05, 0), _lick)


func _lick() -> void:
	if not full:
		return
	full = false
	licked += 1
	sound("jazz_cellar_lap", Vector3.ZERO, -16.0)
	Lull.of(self).tell(&"milk", {"times": licked})
	_show()


func _show() -> void:
	_milk.visible = full
	_prints.visible = licked > 0 and not full
	_handle.prompt = "Look at the saucer" if full else "Pour some milk"


func capture() -> Variant:
	return [full, licked]


func restore(state: Variant) -> void:
	full = bool((state as Array)[0])
	licked = int((state as Array)[1])
	_show()
	if full:
		FloorManager.when_complete(_wait)
