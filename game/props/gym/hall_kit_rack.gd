extends Prop
## Pegs and shelves for the small apparatus: hoops, ribbons and clubs. Each can
## be taken and hung back up.

const HOOPS: Array[String] = ["#e4572e r0.4", "#f1ece0 r0.4", "#7fb9e0 r0.4"]
const RIBBONS: Array[String] = ["#e4572e r0.6", "#f2b632 r0.6", "#1f57b8 r0.6"]

var _hung: Array[Node3D] = []
var _here: Array[bool] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	for i: int in 3:
		var hoop := pivot(Vector3(-0.42 + i * 0.05, 1.42, 0.09 + i * 0.045))
		hoop.add_child(GymHallHoop.ring(HOOPS[i]))
		hoop.rotation.z = 0.05 * i
		_place(hoop, Vector3(0.2, 0.26, 0.05), Vector3(-0.56 + i * 0.14, 1.42 + 0.36 * (1.0 if i == 1 else 0.86), 0.09 + i * 0.045), "hoop")
	for i: int in 3:
		var ribbon := pivot(Vector3(0.22 + i * 0.17, 1.62, 0.1))
		cylinder(0.006, 0.5, Vector3(0, -0.18, 0), "#f1ece0 r0.4", ribbon)
		var loops: Array[Vector3] = []
		for step: int in 40: # Wound up in a long skein.
			loops.append(Vector3(0.028 * sin(step * 0.9), -0.02 - 0.17 * (1.0 + cos(step * 0.9)), 0.02 + step * 0.0006))
		tube(loops, 0.006, RIBBONS[i], ribbon)
		_place(ribbon, Vector3(0.14, 0.56, 0.1), Vector3(0.22 + i * 0.17, 1.46, 0.12), "ribbon")


func _place(node: Node3D, size: Vector3, at: Vector3, what: String) -> void:
	var which := _hung.size()
	_hung.append(node)
	_here.append(true)
	_handles.append(handle("Take a " + what, size, at, func(player: Player) -> void: _swap(player, which, what)))


func _swap(player: Player, which: int, what: String) -> void:
	var hands := Hands.of(player)
	if _here[which]:
		if hands.item != null and String(hands.item.id).begins_with(what):
			return
		var held: Held = GymHallHoop.new(HOOPS[which % 3], which % 3) if what == "hoop" else GymHallRibbon.new(RIBBONS[which % 3], which % 3)
		_set_here(which, what, false)
		sound("gym_hall_wood", _hung[which].position, -12.0, 1.3)
		hands.take(held)
	elif hands.item != null and hands.item.id == StringName("%s:%d" % [what, which % 3]):
		hands.discard()
		_set_here(which, what, true)
		sound("gym_hall_wood", _hung[which].position, -12.0, 1.1)
	else:
		player.hint_changed.emit("The %s that hangs here is not in your hands" % what)


func _set_here(which: int, what: String, here: bool) -> void:
	_here[which] = here
	_hung[which].visible = here
	_handles[which].prompt = ("Take a " if here else "Hang up the ") + what
