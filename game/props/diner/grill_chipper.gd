extends Prop
## A potato chipper on the wall: put a potato in, pull the lever, and fries fall in the bucket.

const LEVER := Vector3(0, 0.3, 0.07)
const FULL := 8

var cut := 0

var _lever: Node3D
var _potato: Node3D
var _heap: MeshInstance3D
var _use: Interactable
var _busy := false


func _ready() -> void:
	remember()
	_lever = pivot(LEVER)
	const IRON := "#8d9498 r0.35 m0.8"
	var made := BowlingAssembly.new()
	made.tube([Vector3(0, 0, 0), Vector3(0, 0.05, 0.12), Vector3(0, 0.07, 0.3)], 0.011, IRON, 8)
	made.rounded(Vector3(0.034, 0.034, 0.12), 0.014, Vector3(0, 0.075, 0.34), "#c4202b r0.35", Vector3(-6, 0, 0))
	made.cylinder(0.022, 0.09, Vector3.ZERO, IRON, Vector3(0, 0, 90))
	part(made.build(), Vector3.ZERO, _lever)
	_potato = pivot(Vector3(0, 0.2, 0.1))
	var spud := part(Shapes.sphere(Vector3(0.062, 0.1, 0.058), Blocks.material("#a47a48 r0.8"), 14), Vector3.ZERO, _potato)
	spud.name = "Spud"
	_heap = part(DinerGrillFood.piece("fries"), Vector3(0, -0.62, 0.17))
	_heap.set_instance_shader_parameter(&"done", Vector2(0.05, 0.05))
	_use = handle("Pull the lever", Vector3(0.24, 0.5, 0.45), Vector3(0, 0.27, 0.22), _pull)
	_show()


func _pull(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	if cut >= FULL: # Somebody needed them.
		cut = 0
	var move := create_tween()
	move.tween_property(_lever, "rotation:x", 0.85, 0.32).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	move.parallel().tween_property(_potato, "scale:y", 0.05, 0.2).set_delay(0.12)
	move.tween_callback(func() -> void:
		cut += 1
		_potato.hide()
		_show()
		if cut == FULL:
			Captions.say(self, "A full bucket. It never stays that way."))
	move.tween_property(_lever, "rotation:x", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	move.tween_callback(func() -> void:
		_potato.scale = Vector3.ONE
		_potato.show()
		sound("diner_grill_plop", _potato.position, -14.0, 0.8)
		_busy = false)
	sound("diner_grill_chipper", LEVER, -5.0, randf_range(0.95, 1.05))
	_fall()


## A few sticks drop from the blades.
func _fall() -> void:
	for i: int in 5:
		var stick := box(Vector3(0.008, 0.075, 0.008), Vector3((i - 2) * 0.012, 0.08, 0.1 + 0.01 * (i % 2)), "#efe0ae r0.5")
		var drop := stick.create_tween()
		drop.tween_interval(0.22 + 0.02 * i)
		drop.tween_property(stick, "position:y", -0.58, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		drop.tween_callback(stick.queue_free)


func _show() -> void:
	var some := float(cut) / FULL
	_heap.visible = cut > 0
	_heap.scale = Vector3(0.9 + 0.5 * some, 0.5 + 1.8 * some, 1.2 + 0.6 * some)


func capture() -> Variant:
	return cut


func restore(state: Variant) -> void:
	cut = int(state)
	_show()
