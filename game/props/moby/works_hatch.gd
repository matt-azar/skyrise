class_name MobyWorksHatch
extends Prop
## The main hatch, "hermetically closed, like a closet walled up". Its wedges can be
## driven home, and work loose again while nobody looks. It can be knocked on.

const HALF := 0.7
const TOP := 0.44
## Each wedge: which side (degrees about Y), how far along it, and whether it works loose.
const WEDGES: Array[Vector3] = [Vector3(0, -0.4, 0), Vector3(0, 0.05, 1), Vector3(0, 0.45, 0), Vector3(180, -0.42, 1), Vector3(180, 0.0, 0), Vector3(180, 0.42, 0)]

var tight: Array[bool] = [true, false, true, false, true, true]
var knocks := 0

var _pins: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _waiting := false


func _ready() -> void:
	remember()
	for i: int in WEDGES.size():
		var side := pivot(Vector3.ZERO)
		side.rotation.y = deg_to_rad(WEDGES[i].x)
		var pin := pivot(Vector3.ZERO, side)
		part(MobyWorksMold.new().prism([Vector2(-0.075, -0.018), Vector2(0.075, -0.022), Vector2(0.075, 0.022), Vector2(-0.075, 0.004)], 0.035, Vector3.ZERO, "#7d6444 r0.75").mesh(), Vector3.ZERO, pin)
		_pins.append(pin)
		_handles.append(handle("Drive the wedge home", Vector3(0.26, 0.16, 0.16), Vector3(WEDGES[i].y, 0.3, HALF + 0.09), _on_wedge.bind(i), side))
	handle("Knock on the hatch", Vector3(0.5, 0.1, 0.5), Vector3(0, TOP + 0.03, 0), func(_player: Player) -> void: knock())
	_show()


func _show() -> void:
	for i: int in WEDGES.size():
		_pins[i].position = Vector3(WEDGES[i].y + (0.0 if tight[i] else 0.055), 0.3 + (0.0 if tight[i] else 0.012), HALF + 0.075)
		_pins[i].rotation.z = 0.0 if tight[i] else 0.2
		_handles[i].enabled = not tight[i]


func _on_wedge(_player: Player, i: int) -> void:
	tight[i] = true
	sound("moby_works_wedge", Vector3(WEDGES[i].y, 0.3, HALF))
	_show()
	_loosen(i)


func _loosen(i: int) -> void:
	if WEDGES[i].z < 1.0:
		return
	await get_tree().create_timer(90.0, false).timeout
	while is_inside_tree():
		var ship := Pequod.of(self)
		if ship == null or not ship.is_watched(_pins[i].global_position):
			break
		await get_tree().create_timer(4.0, false).timeout
	if is_inside_tree():
		tight[i] = false
		_show()


func knock() -> void:
	if _waiting:
		return
	_waiting = true
	knocks += 1
	for i: int in 3:
		sound("moby_works_wedge", Vector3(0, TOP, 0), -6.0, 0.7)
		await get_tree().create_timer(0.28).timeout
	if knocks == 1 or knocks % 4 == 0:
		await get_tree().create_timer(2.6).timeout
		sound("moby_works_answer", Vector3(0, 0.1, 0))
		await get_tree().create_timer(2.4).timeout
		if knocks == 1:
			Captions.say(self, "Somebody stows casks down there. Or the casks do it themselves.")
	else:
		await get_tree().create_timer(1.2).timeout
	_waiting = false


func capture() -> Dictionary:
	return {"tight": tight.duplicate(), "knocks": knocks}


func restore(state: Dictionary) -> void:
	knocks = int(state.get("knocks", knocks))
	var was: Array = state.get("tight", tight)
	for i: int in mini(was.size(), tight.size()):
		tight[i] = bool(was[i])
	_show()
