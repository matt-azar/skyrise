class_name LabLifeFront
extends LabLife
## The habitat's door, which never stays shut, its glass, and the hook with the
## flashlight. The origin is the habitat's middle, and the door is in its west wall.

const HINGE := Vector3(-3.05, 0, 0.55)
const OPEN := 2.4
const HOOK := Vector3(-3.13, 1.3, -2.17)

var _door: Node3D
var _handle: Interactable
var _lamp: MeshInstance3D
var _is_shut := false


func _ready() -> void:
	_door = pivot(HINGE)
	var frame := "#b9bcbd r0.35 m0.85"
	for bar: Array in [[Vector3(0.035, 2.0, 0.05), Vector3(0, 1.02, -0.025)], [Vector3(0.035, 2.0, 0.05), Vector3(0, 1.02, -1.055)],
			[Vector3(0.035, 0.05, 1.08), Vector3(0, 0.045, -0.54)], [Vector3(0.035, 0.05, 1.08), Vector3(0, 2.0, -0.54)], [Vector3(0.035, 0.05, 1.08), Vector3(0, 0.75, -0.54)]]:
		rounded(bar[0], 0.006, bar[1], frame, _door)
	rounded(Vector3(0.018, 0.66, 1.0), 0.004, Vector3(0, 0.4, -0.54), "#e4dfcd r0.5", _door)
	box(Vector3(0.008, 1.2, 0.99), Vector3(0, 1.375, -0.54), "glass", _door)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.02, 1.0, -0.99), Vector3(side * 0.055, 1.0, -0.99), Vector3(side * 0.055, 1.18, -0.99), Vector3(side * 0.02, 1.18, -0.99)], 0.009, frame, _door)
	_door.rotation.y = -OPEN
	_handle = handle("Close the door", Vector3(0.12, 1.9, 1.0), Vector3(0, 1.0, -0.54), _close, _door)
	_handle.name = "Door"
	for spot: Array in [["TapNorth", Vector3(4.6, 0.9, 0.05), Vector3(0.2, 1.4, -2.2)], ["TapWest", Vector3(0.05, 0.9, 1.35), Vector3(-3.05, 1.5, 1.4)]]:
		handle("Tap on the glass", spot[1], spot[2], func(player: Player) -> void:
			var way := to_local(player.camera.global_position - player.camera.global_basis.z)
			sound("lab_life_glass_tap", way, -8.0)
			if nine() != null:
				nine().tapped(to_global(way))).name = spot[0]
	_paint_walls()
	_plant()
	_lamp = part(LabLifeFlashlight.body_mesh(), HOOK)
	_lamp.rotation = Vector3(-PI / 2.0, 0, 0)
	_lamp.position += Vector3(-0.03, -0.09, 0)
	handle("Take the flashlight", Vector3(0.14, 0.3, 0.14), HOOK + Vector3(-0.03, -0.09, 0), _use_hook).name = "Hook"


func _close(_player: Player) -> void:
	if _is_shut:
		return
	_is_shut = true
	_handle.enabled = false
	noise("door_close", HINGE + Vector3(0, 1, -0.5), -10.0, 1.2, 0.8)
	var tween := create_tween()
	tween.tween_property(_door, ^"rotation:y", 0.0, 0.8).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(1.6)
	tween.tween_callback(func() -> void:
		sound("lab_life_rod", HINGE + Vector3(0, 1, -1.0), -8.0, 1.3)
		say("The latch has been removed, and the door swings open again."))
	tween.tween_property(_door, ^"rotation:y", -OPEN, 1.6).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		_is_shut = false
		_handle.enabled = true)


func _use_hook(player: Player) -> void:
	if Hands.has(self, "flashlight"):
		Hands.of(player).discard()
		_lamp.show()
	elif _lamp.visible:
		Hands.of(player).take(LabLifeFlashlight.new())
		_lamp.hide()
		tell_hint()
	else:
		_lamp.show() # It was put down somewhere. There is another.
	sound("lab_life_rod", HOOK, -12.0, 1.4)


func tell_hint() -> void:
	say("The tag says to shine it on the habitat's floor and never at Specimen 9.")


## Sgt. Dell's lake goes along the east wall and then the south wall.
func _paint_walls() -> void:
	const HIGH := 2.42
	const EAST := 4.4 / 10.5
	var paint := paper("mural.webp")
	part(card(Vector2(4.36, HIGH), Rect2(0, 0, EAST, 1), paint), Vector3(3.015, HIGH / 2.0 + 0.01, 0)).rotation.y = -PI / 2.0
	part(card(Vector2(6.02, HIGH), Rect2(EAST, 0, 1.0 - EAST, 1), paint), Vector3(0, HIGH / 2.0 + 0.01, 2.165)).rotation.y = PI


## Long grass at the foot of the painting, and tufts here and there.
func _plant() -> void:
	var tuft := Flora.new(17)
	for i: int in 7:
		var tall := tuft.vary(0.2, 0.08)
		tuft.leaf(Flora.aim(Vector3(tuft.vary(0, 0.05), 0, tuft.vary(0, 0.05)), i * 137.0, tuft.vary(72, 12)), tall, 0.015, 45.0, tuft.shade(Color("5f7a3c"), 0.2), Color("93a058"), [1.0, 0.8, 0.0], 14.0)
	var dice := RandomNumberGenerator.new()
	dice.seed = 22
	var places: Array[Transform3D] = []
	while places.size() < 130:
		var at := Vector2(dice.randf_range(-2.95, 2.95), dice.randf_range(-2.1, 2.1))
		var to_back := minf(3.0 - at.x, 2.15 - at.y)
		if to_back > 0.55 and dice.randf() > 0.07 or absf(at.x + 0.35) < 0.75 and absf(at.y - 1.4) < 0.72:
			continue
		if LabLifeNine.TENT_MIDDLE.distance_to(at) < 0.85 or at.distance_to(Vector2(-0.9, -0.3)) < 1.1:
			continue
		var size := dice.randf_range(0.7, 1.5) if to_back < 0.55 else dice.randf_range(0.35, 0.6)
		places.append(Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3(size, size * dice.randf_range(0.8, 1.2), size)), Vector3(at.x, 0.012, at.y)))
	many(tuft.mesh(Flora.material(0.3, 0.0, 0.6)), places)
