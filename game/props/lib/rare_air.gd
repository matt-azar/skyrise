extends Prop
## The hygrometer on the wall. It must read 50. It falls while the gate stands open.

const GOOD := 50.0
const POOR := 41.0
const TICK := 2.0

var reading := 46.0

var _needle: Node3D
var _praised := false


func _ready() -> void:
	remember()
	var face: Array[Array] = [
		[Ironwork.spun([Vector2(0, 0), Vector2(0.115, 0), Vector2(0.12, 0.012), Vector2(0.118, 0.035), Vector2(0.104, 0.04), Vector2(0.102, 0.024), Vector2(0, 0.024)], "lib_brass_loose", 36), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)],
		[Ironwork.spun([Vector2(0, 0.0255), Vector2(0.102, 0.0255)], "#e9e0c6 r0.8 g0.12", 36), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)]]
	for i: int in 21:
		var turn := _angle(i * 5.0)
		var long := 0.014 if i % 2 == 0 else 0.008
		var ink := "#8f2a20 r0.8" if i == 10 else "#2a2018 r0.8"
		face.append([Ironwork.box(Vector3(0.0045 if i == 10 else 0.0018, long, 0.001), 0.0, ink), Transform3D(Basis(Vector3.BACK, turn), Vector3(0, 0, 0.0262)) * Transform3D(Basis.IDENTITY, Vector3(0, 0.093 - long / 2.0, 0))])
	part(Ironwork.join(face), Vector3.ZERO)
	for i: int in 6:
		var turn := _angle(i * 20.0)
		words(str(i * 20), 0.013, Vector3(-sin(turn) * 0.067, cos(turn) * 0.067, 0.027), Color("2a2018"), "serif").visibility_range_end = 4.0
	words("HUMIDITY", 0.0095, Vector3(0, -0.035, 0.027), Color("2a2018"), "serif").visibility_range_end = 4.0
	_needle = pivot(Vector3(0, 0, 0.03))
	part(Ironwork.join([[Ironwork.box(Vector3(0.003, 0.09, 0.0015), 0.0, "#1b1a19 r0.4"), Vector3(0, 0.035, 0)], [Shapes.sphere(Vector3(0.014, 0.014, 0.008), Blocks.material("lib_brass_loose"), 12), Vector3.ZERO]]), Vector3.ZERO, _needle)
	handle("Read the hygrometer", Vector3(0.25, 0.25, 0.06), Vector3(0, 0, 0.03), _read)
	_needle.rotation.z = _angle(reading)
	var timer := Timer.new()
	timer.wait_time = TICK
	timer.autostart = true
	timer.timeout.connect(tick.bind(TICK))
	add_child(timer)


func capture() -> Dictionary:
	return {"reading": reading}


func restore(state: Dictionary) -> void:
	reading = clampf(float(state.get("reading", reading)), POOR, GOOD)
	_needle.rotation.z = _angle(reading)


func _angle(percent: float) -> float:
	return deg_to_rad(lerpf(135.0, -135.0, percent / 100.0))


func is_open() -> bool:
	var gate := get_tree().get_first_node_in_group(LibRareGate.GROUP) as LibRareGate
	return gate != null and gate.open


## It falls in about two minutes and takes three to come back.
func tick(seconds: float) -> void:
	var before := reading
	reading = move_toward(reading, POOR if is_open() else GOOD, seconds * (0.075 if is_open() else 0.05))
	if absf(before - reading) > 0.0001:
		_needle.rotation.z = _angle(reading)
	if reading >= GOOD and not _praised:
		_praised = true
		var library := Lanthorn.of(self)
		if library != null:
			library.memory["rare_air"] = true


func _read(_player: Player) -> void:
	var now := roundi(reading)
	if now >= int(GOOD):
		Captions.say(self, "50. A card tucked in the frame: “Thank you. The books thank you. Lower your voice.”", 4.5)
	elif is_open():
		Captions.say(self, "%d, and falling. The gate is open. A card says: “It must read 50. You know why. Shut the gate.”" % now, 5.0)
	else:
		Captions.say(self, "%d, and rising. Vellum remembers being a calf. Too dry and it curls up to go home." % now, 5.0)
