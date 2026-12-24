class_name HauntedMousetrap
extends Prop
## A mousetrap and the rat it is for. The rat wins.

const SAYS: Array[String] = ["The cheese is gone. The trap has been set again, better.", "The cheese is gone. In its place, a button.", "The cheese is gone. There is a very small thank-you note.", "The cheese is gone. The trap has been polished."]

var has_cheese := true
var visits := 0

var _bar: Node3D
var _cheese: MeshInstance3D
var _gift: MeshInstance3D
var _handle: Interactable
var _rat: Node3D
var _tail: Node3D
var _run: Tween
var _rest := 12.0


func _ready() -> void:
	remember()
	_bar = pivot(Vector3(0, 0.014, 0.0))
	HotelFood.bar(_bar, [Vector3(-0.034, 0, 0), Vector3(-0.034, 0.002, -0.07), Vector3(0.034, 0.002, -0.07), Vector3(0.034, 0, 0)], 0.002, "haunted_iron")
	HotelFood.bar(self, [Vector3(-0.036, 0.016, 0), Vector3(0.036, 0.016, 0)], 0.005, "haunted_iron")
	box(Vector3(0.03, 0.003, 0.03), Vector3(0, 0.015, 0.045), "haunted_brass")
	_cheese = part(Shapes.prism(PackedVector2Array([Vector2(-0.015, 0), Vector2(0.015, 0), Vector2(0.015, 0.016)]), 0.02, Blocks.material("#c89a38 r0.6")), Vector3(0, 0.017, 0.045))
	_gift = cylinder(0.008, 0.003, Vector3(0, 0.019, 0.045), "#3a5a6a r0.3")
	_gift.hide()
	_handle = handle("", Vector3(0.2, 0.12, 0.26), Vector3(0, 0.05, 0), _use)
	_add_rat()
	HauntedHouse.behind_back(self, 9.0, Vector3(0, 0.05, 0), func() -> void:
		if has_cheese and randf() < 0.5:
			_bait(false)
			visits += 1)
	_bait(true)


func capture() -> Variant:
	return {"cheese": has_cheese, "visits": visits}


func restore(state: Variant) -> void:
	visits = int((state as Dictionary).visits)
	_bait(bool(state.cheese))


func _bait(cheese: bool) -> void:
	has_cheese = cheese
	_cheese.visible = cheese
	_gift.visible = not cheese
	_handle.prompt = "Touch the trap" if cheese else "Put out more cheese"


func _use(_by: Player) -> void:
	if not has_cheese:
		Captions.say(self, SAYS[maxi(visits - 1, 0) % SAYS.size()])
		_bait(true)
		return
	sound("haunted_table_snap", Vector3.ZERO, -8.0)
	var snap := create_tween()
	snap.tween_property(_bar, ^"rotation:x", PI, 0.05)
	snap.tween_interval(1.4)
	snap.tween_property(_bar, ^"rotation:x", 0.0, 0.9)
	Captions.say(self, "Snap. It sets itself again, slowly. Somewhere, somebody small laughs.")


# --- The rat runs along the wall from the icebox to the dresser and back.


func _add_rat() -> void:
	_rat = pivot(Vector3.ZERO)
	_rat.top_level = true
	var fur := "#2a2420 r1"
	HotelFood.ball(_rat, Vector3(0.07, 0.065, 0.14), Vector3(0, 0.038, -0.02), fur, 14)
	HotelFood.ball(_rat, Vector3(0.05, 0.048, 0.08), Vector3(0, 0.045, 0.07), fur, 12)
	HotelFood.ball(_rat, Vector3(0.012, 0.011, 0.014), Vector3(0, 0.043, 0.112), "#8a5a54 r0.5", 8)
	for side: float in [-1.0, 1.0]:
		HotelFood.ball(_rat, Vector3(0.026, 0.028, 0.006), Vector3(side * 0.02, 0.072, 0.052), "#6a4a44 r0.8", 10)
		HotelFood.ball(_rat, Vector3.ONE * 0.008, Vector3(side * 0.017, 0.054, 0.093), "#d8b060 r0.1 g1.2", 8)
		for z: float in [-0.05, 0.04]:
			HotelFood.ball(_rat, Vector3(0.014, 0.012, 0.026), Vector3(side * 0.026, 0.006, z), "#8a5a54 r0.8", 8)
	_tail = pivot(Vector3(0, 0.03, -0.085), _rat)
	HotelFood.bar(_tail, [Vector3.ZERO, Vector3(0.012, -0.01, -0.05), Vector3(-0.012, -0.018, -0.1), Vector3(0.01, -0.022, -0.16)], 0.004, "#7a5048 r0.8")
	_rat.hide()


func scurry() -> void:
	if _run != null and _run.is_running():
		return
	var here := (get_parent() as Node3D).global_position.y + position.y + 0.002
	var path: Array[Vector3] = [Vector3(19.7, here, 2.3), Vector3(19.72, here, 3.4), Vector3(19.6, here, 4.4), Vector3(18.7, here, 4.35)]
	if visits % 2:
		path.reverse()
	_rat.global_position = path[0]
	_rat.show()
	sound("haunted_table_scurry", Vector3.ZERO, -12.0)
	_run = create_tween()
	for i: int in range(1, path.size()):
		var way := path[i] - path[i - 1]
		_run.tween_property(_rat, ^"global_rotation:y", atan2(way.x, way.z), 0.08)
		_run.tween_property(_rat, ^"global_position", path[i], way.length() / 2.4)
		if i == 1:
			_run.tween_interval(0.9) # Stops to look at you.
	_run.tween_callback(_rat.hide)


func _process(delta: float) -> void:
	if _rat.visible:
		_tail.rotation.y = sin(Time.get_ticks_msec() / 60.0) * 0.4
	_rest -= delta
	if _rest < 0.0:
		_rest = randf_range(25.0, 70.0)
		var house := HauntedHouse.of(self)
		if house != null and house.player_place() == "kitchen":
			scurry()
