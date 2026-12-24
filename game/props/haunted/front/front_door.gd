class_name HauntedFrontDoor
extends HauntedProp
## What hangs on the front door: a crepe wreath, a brass moth to knock with and
## a letter slot to look through. It finds the door in the wall and moves with it.
##
## It stands in front of the door and faces the yard. Knocking tells the house
## "knock", and now and then something inside knocks back.

const LOOK_SECONDS := 4.5

var knocks := 0

var _door: Door
var _set: Node3D
var _moth: Node3D
var _flap: Node3D
var _peep: PropStation
var _mask: Node3D
var _ghost: HauntedGhost
var _voice: Voice
var _busy := false
var _looks := 0


func _ready() -> void:
	FloorManager.when_complete(_dress)


## The door it hangs on.
func door() -> Door:
	return _door


func knock(_by: Player = null) -> void:
	if _busy:
		return
	_busy = true
	knocks += 1
	sound("haunted_front_knock", Vector3(0, 1.4, 0), -3.0)
	var tween := create_tween()
	for i: int in 3:
		tween.tween_property(_moth, ^"rotation:x", -0.7, 0.2).set_ease(Tween.EASE_OUT)
		tween.tween_property(_moth, ^"rotation:x", 0.0, 0.08).set_ease(Tween.EASE_IN)
		tween.tween_interval(0.14)
	tween.tween_interval(2.0)
	tween.tween_callback(_answer)
	var house := HauntedHouse.of(self)
	if house != null:
		house.tell(&"knock", {"at": global_position})
	fact("haunted_front_knocker")


func _answer() -> void:
	_busy = false
	var house := HauntedHouse.of(self)
	if house == null:
		return
	if house.is_at_peace():
		_door.open(global_position)
		_voice.speak("haunted_front/welcome")
	elif knocks % 3 == 0:
		_voice.speak("haunted_front/closed")
	elif house.is_restless() and (knocks == 1 or randf() < 0.55):
		sound("haunted_front_answer", Vector3(0, 1.3, -0.4), 0.0)
		house.gutter(global_position, 9.0, 2.5)


func _dress() -> void:
	_voice = Voice.add_to(self, Vector3(0, 1.4, -0.6), -2.0)
	var best := 2.5
	var root := get_parent()
	while root.get_parent() != null and not root.get_parent() is FloorManager and root.get_parent() != get_tree().root:
		root = root.get_parent()
	for found: Node in root.find_children("*", "Door", true, false):
		var away := (found as Door).global_position.distance_to(global_position)
		if away < best:
			best = away
			_door = found as Door
	_set = Node3D.new()
	if _door == null: # A test of this prop alone.
		add_child(_set)
	else:
		_door.get_child(0).add_child(_set)
		var side := signf(_door.to_local(global_position).z)
		_set.transform = Transform3D(Basis.IDENTITY if side > 0.0 else Basis(Vector3.UP, PI), Vector3(_door.width / 2.0, 0, side * (Door.THICKNESS / 2.0 + 0.012)))
	_hang_wreath()
	_hang_moth()
	_cut_slot()
	Blocks.light_from_probes(_set)


func _hang_wreath() -> void:
	var ring: Array[Vector3] = []
	for i: int in 21:
		var turn := TAU * i / 20.0
		ring.append(Vector3(cos(turn) * 0.17, 1.86 + sin(turn) * 0.17, 0.045))
	tube(ring, 0.04, "haunted_velvet_black", _set)
	for i: int in 26: # Gathered crepe.
		var turn := TAU * i / 26.0
		var lump := ball(0.036, Vector3(cos(turn) * (0.17 + 0.02 * sin(i * 2.6)), 1.86 + sin(turn) * (0.17 + 0.02 * sin(i * 2.6)), 0.062 + 0.012 * cos(i * 1.9)), "haunted_velvet_black", _set)
		lump.scale = Vector3(1.0, 0.55, 0.8)
		lump.rotation.z = turn + 0.6
	for side: float in [-1.0, 1.0]:
		var tail := part(HauntedShapes.prism(PackedVector2Array([Vector2(-0.03, 0), Vector2(0.03, 0), Vector2(0.04, -0.13), Vector2(0.0, -0.1), Vector2(-0.04, -0.13)]), 0.006, Blocks.material("haunted_velvet_black")), Vector3(side * 0.02, 1.68, 0.09), _set)
		tail.rotation.z = side * 0.55
	for i: int in 3: # Dried lilies.
		for petal: int in 5:
			var leaf := part(HauntedShapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.014, 0.03), Vector2(0, 0.075), Vector2(-0.014, 0.03)]), 0.002, Blocks.material("#b8a888 r0.9")), Vector3((i - 1) * 0.06, 1.69 + absf(i - 1) * 0.02, 0.105), _set)
			leaf.rotation = Vector3(0.5, 0, TAU * petal / 5.0 + i)


func _hang_moth() -> void:
	var brass := "haunted_brass"
	lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.05, 0.005), Vector2(0.03, 0.012), Vector2(0, 0.014)], Vector3(0, 1.42, 0), brass, _set).rotation.x = PI / 2.0
	_moth = pivot(Vector3(0, 1.4, 0.022), _set)
	for side: float in [-1.0, 1.0]:
		var upper: Array[Vector2] = [Vector2(0.004, 0.0), Vector2(0.05, 0.035), Vector2(0.105, 0.045), Vector2(0.115, 0.02), Vector2(0.085, -0.03), Vector2(0.03, -0.045), Vector2(0.004, -0.04)]
		var lower: Array[Vector2] = [Vector2(0.004, -0.035), Vector2(0.05, -0.04), Vector2(0.07, -0.075), Vector2(0.045, -0.115), Vector2(0.015, -0.09)]
		for wing: Array[Vector2] in [upper, lower]:
			var outline := PackedVector2Array()
			for point: Vector2 in wing:
				outline.append(Vector2(point.x * side, point.y))
			part(HauntedShapes.prism(outline, 0.008, Blocks.material(brass)), Vector3(0, 0, 0.004), _moth).rotation.y = -side * 0.18
		ball(0.009, Vector3(side * 0.08, 0.012, 0.018), "#2a1c10 r0.5", _moth)
		tube([Vector3(0, 0.01, 0.01), Vector3(side * 0.02, 0.04, 0.016), Vector3(side * 0.035, 0.05, 0.012)], 0.002, brass, _moth)
	part(HauntedShapes.sphere(Vector3(0.03, 0.15, 0.03), Blocks.material(brass)), Vector3(0, -0.05, 0.012), _moth)
	ball(0.017, Vector3(0, -0.125, 0.012), brass, _moth)
	ball(0.012, Vector3(0, 1.32, 0.006), brass, _set)
	handle("Knock", Vector3(0.28, 0.26, 0.06), Vector3(0, 1.4, 0.05), knock, _set)
	words("65", 0.09, Vector3(0, 2.13, 0.01), Color("c9a258"), "serif_bold", _set).shaded = true


func _cut_slot() -> void:
	var brass := "haunted_brass"
	rounded(Vector3(0.32, 0.09, 0.008), 0.003, Vector3(0, 1.03, 0.006), brass, _set)
	box(Vector3(0.25, 0.04, 0.002), Vector3(0, 1.025, 0.011), "#050404 r1", _set)
	_flap = pivot(Vector3(0, 1.05, 0.012), _set)
	rounded(Vector3(0.262, 0.05, 0.005), 0.002, Vector3(0, -0.025, 0.004), brass, _flap)
	handle("Look through the letter slot", Vector3(0.34, 0.14, 0.05), Vector3(0, 1.03, 0.04), _look, _set)
	_peep = station("", "", Vector3(0.02, 0.02, 0.02), Vector3(0, 1.03, 0.0), Vector3(0, 1.12, -0.5), Vector3(0, 1.78, -6.0))
	_peep.collision_layer = 0
	_peep.field_of_view = 62.0
	_mask = pivot(Vector3.ZERO, _peep.view)
	for side: float in [-1.0, 1.0]: # The slot's edges, close to the eye.
		box(Vector3(1.0, 0.3, 0.001), Vector3(0, side * 0.196, -0.12), "#020202 r1", _mask)
	_mask.hide()
	_ghost = HauntedGhost.add_to(self, "stranger", Vector3(0.0, 2.0, -6.3))
	_peep.finished.connect(func() -> void:
		_mask.hide()
		_flap.rotation.x = 0.0
		_ghost.fade(0.2)
		_shut_slot.call_deferred())


## The flap falls. Not while the floor is being taken away, when nothing can sound.
func _shut_slot() -> void:
	if is_inside_tree():
		sound("haunted_front_flap", Vector3(0, 1.0, 0), -8.0)


func _look(by: Player) -> void:
	if _door != null and _door.is_open:
		Captions.say(self, "The door is open. It seems rude.")
		return
	_looks += 1
	sound("haunted_front_flap", Vector3(0, 1.0, 0), -8.0)
	_flap.rotation.x = -1.2
	_peep.use(by)
	_mask.show()
	var house := HauntedHouse.of(self)
	if house == null or house.is_at_peace():
		Captions.say(self, "The hall is warm, and looks pleased with itself.")
	elif house.is_restless() and _looks % 2 == 1: # Somebody on the landing, until they see you.
		_ghost.position = Vector3(1.3, 2.0, -6.3)
		_ghost.appear(1.0, 0.75)
		_ghost.glide(Vector3(-1.2, 2.0, -6.3), LOOK_SECONDS)
		await get_tree().create_timer(LOOK_SECONDS - 0.8).timeout
		_ghost.fade(0.8)
	else:
		_voice.speak("haunted_front/deliveries")
