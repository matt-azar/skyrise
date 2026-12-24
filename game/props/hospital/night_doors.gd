class_name HospitalNightDoors
extends Prop
## Cupboards whose doors swing open, and things on their shelves to take. What is taken
## is back when nobody has looked for a while: the kitchen looks after itself.

## [name, x, y, z of the middle, width, height, "left" or "right" for its hinge]
@export var doors: Array = []
## [food, x, y, z of its underside]. See HospitalNightFood.
@export var shelves: Array = []
@export var paint := "#ece9de r0.22"
@export var latch := "chrome"

var open: Array[bool] = []

var _hinges: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in doors.size():
		_make_door(i)
	for place: Array in shelves:
		_stock(String(place[0]), Vector3(place[1], place[2], place[3]))


func capture() -> Variant:
	return {"open": open}


func restore(state: Variant) -> void:
	var saved: Array = (state as Dictionary).get("open", []) if state is Dictionary else []
	for i: int in mini(saved.size(), open.size()):
		swing(i, bool(saved[i]), true)


func swing(which: int, now: bool, instant := false) -> void:
	open[which] = now
	var side := 1.0 if doors[which][6] == "right" else -1.0
	var turn := side * deg_to_rad(108.0) if now else 0.0
	_handles[which].prompt = ("Close the " if now else "Open the ") + String(doors[which][0])
	if instant:
		_hinges[which].rotation.y = turn
		return
	_door_sound(now, _hinges[which].position)
	create_tween().tween_property(_hinges[which], "rotation:y", turn, 0.45).set_trans(Tween.TRANS_SINE)


func _door_sound(now: bool, at: Vector3) -> void:
	sound("cupboard_open" if now else "cupboard_close", at, -10.0)


func _make_door(i: int) -> void:
	var about: Array = doors[i]
	var side := 1.0 if about[6] == "right" else -1.0
	var size := Vector3(about[4], about[5], 0.02)
	var hinge := pivot(Vector3(float(about[1]) + side * size.x / 2.0, about[2], about[3]))
	var middle := Vector3(-side * size.x / 2.0, 0, 0)
	rounded(size, 0.007, middle, paint, hinge)
	_dress(i, hinge, middle, size, side)
	_hinges.append(hinge)
	open.append(false)
	_handles.append(handle("Open the " + String(about[0]), size + Vector3(0, 0, 0.05), middle, func(_player: Player) -> void: swing(i, not open[i]), hinge))


## Handle and trim. Lockers have their own.
func _dress(_which: int, hinge: Node3D, middle: Vector3, size: Vector3, side: float) -> void:
	var at := middle + Vector3(-side * (size.x / 2.0 - 0.045), size.y * 0.18, 0.012)
	tube([at + Vector3(0, 0.05, 0), at + Vector3(0, 0.045, 0.022), at + Vector3(0, -0.045, 0.022), at + Vector3(0, -0.05, 0)], 0.005, latch, hinge)


func _stock(food: String, at: Vector3) -> void:
	var shown := HospitalNightFood.make(food)
	shown.position = at
	add_child(shown)
	var take := handle("Take the " + shown.title.to_lower().trim_suffix(", no butter"), shown.size + Vector3(0.03, 0.03, 0.03), at + Vector3(0, 0.05, 0), func(_player: Player) -> void: pass)
	if food == "lunch":
		take.prompt = "Take the lunch marked LUNCH"
	take.used.connect(func(player: Player) -> void:
		shown.visible = false
		HospitalNight.allow(take, false)
		Hands.of(player).take(HospitalNightFood.make(food))
		sound("clink", at, -14.0)
		await get_tree().create_timer(20.0, false).timeout
		if is_inside_tree():
			HospitalNight.unseen(self, at, func() -> void:
				shown.visible = true
				HospitalNight.allow(take, true)))
