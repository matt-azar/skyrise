extends Prop
## The scorer's control box: clock, horn, score and which game is being played. It
## faces +Z, toward whoever sits behind the table.

const TOP := 0.115
const LEAN := -0.2

var _knob: Node3D
var _panel: Node3D


func _ready() -> void:
	_panel = pivot(Vector3(0, TOP, 0.0))
	_panel.rotation.x = -LEAN
	_button("Start or stop the clock", "CLOCK", -0.27, 0.05, "#3f8f5f r0.4", 0.024, func(court: GymCourt) -> void: court.toggle_clock())
	_button("Reset the clock", "RESET", -0.27, -0.065, "#f1ece0 r0.4", 0.016, func(court: GymCourt) -> void: court.reset_clock())
	_button("Sound the horn", "HORN", -0.165, 0.0, "#d8261c r0.35", 0.034, func(court: GymCourt) -> void: court.horn())
	for side: int in 2:
		var x := -0.045 + side * 0.105
		var home := side == 0
		_button("One more for %s" % ["home", "the visitor"][side], ["HOME", "VISITOR"][side], x, -0.05, "#e4572e r0.4" if home else "#1f57b8 r0.4", 0.019,
				func(court: GymCourt) -> void: court.add(home, 1))
		_button("One less for %s" % ["home", "the visitor"][side], "", x, 0.045, "#e4572e r0.4" if home else "#1f57b8 r0.4", 0.013,
				func(court: GymCourt) -> void: court.add(home, -1))
		words("+", 0.024, Vector3(x + 0.032, 0.004, -0.05), Color("1c2b4a"), "bold", _panel).rotation.x = -PI / 2.0
		words("-", 0.024, Vector3(x + 0.032, 0.004, 0.045), Color("1c2b4a"), "bold", _panel).rotation.x = -PI / 2.0
	_knob = pivot(Vector3(0.215, 0.0, 0.01), _panel)
	cylinder(0.034, 0.026, Vector3(0, 0.013, 0), "#1d1f24 r0.5", _knob)
	box(Vector3(0.008, 0.006, 0.034), Vector3(0, 0.028, -0.015), "#f1ece0 r0.5", _knob)
	for i: int in 4:
		var angle := _turn(i)
		var way := Vector3(-sin(angle), 0, -cos(angle))
		words(["OPEN", "FREE\nTHROWS", "ONE\nMINUTE", "HORSE"][i], 0.015, Vector3(0.215, 0.004, 0.01) + way * 0.068, Color("1c2b4a"), "bold", _panel).rotation.x = -PI / 2.0
	var turn := handle("Pick a game", Vector3(0.1, 0.07, 0.1), Vector3(0.215, 0.03, 0.01), func(_player: Player) -> void:
		var court := GymCourt.of(self)
		if court != null:
			court.set_mode((court.mode + 1) % GymCourt.Mode.size())
			sound("click", Vector3(0.2, TOP, 0), -8.0, 0.7)
			_show(court), _panel)
	turn.name = "Games"
	FloorManager.when_complete(_show.bind(null))


static func _turn(i: int) -> float:
	return deg_to_rad(66.0 - i * 44.0)


func _show(court: GymCourt) -> void:
	if court == null:
		court = GymCourt.of(self)
	if court == null:
		return
	_knob.rotation.y = _turn(court.mode)
	var next: String = GymCourt.TITLES[(court.mode + 1) % GymCourt.Mode.size()]
	(_panel.get_node(^"Games") as Interactable).prompt = "Turn to " + ("Horse" if next.contains("-") else next.capitalize())


func _button(prompt: String, label: String, x: float, z: float, color: String, radius: float, action: Callable) -> void:
	var cap := cylinder(radius, 0.016, Vector3(x, 0.01, z), color, _panel)
	cylinder(radius + 0.006, 0.006, Vector3(x, 0.003, z), "chrome", _panel)
	if not label.is_empty():
		words(label, 0.019, Vector3(x, 0.004, z - radius - 0.018), Color("1c2b4a"), "bold", _panel).rotation.x = -PI / 2.0
	var use := handle(prompt, Vector3(radius * 2.0 + 0.02, 0.05, radius * 2.0 + 0.02), Vector3(x, 0.02, z), func(_player: Player) -> void:
		var court := GymCourt.of(self)
		if court != null:
			action.call(court)
		sound("button", Vector3(x, TOP, z), -8.0)
		var press := create_tween()
		press.tween_property(cap, "position:y", 0.004, 0.05)
		press.tween_property(cap, "position:y", 0.01, 0.12), _panel)
	use.name = (label if not label.is_empty() else "Less%d" % roundi(x * 100)).to_pascal_case()
