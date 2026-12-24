extends Prop
## A shelf of alarm clocks. None of them agrees with the others until somebody
## has had a nap.

## Name, sound, time shown, and what is odd about it.
const CLOCKS: Array[Array] = [["Twin Bell", "loop_mall_beds_alarm_bell", 10.13], ["Dawn Patrol", "loop_mall_beds_alarm_rooster", 5.02], ["Model 9", "loop_mall_beds_alarm_beep", 0.0], ["Foghorn", "loop_mall_beds_alarm_buzz", 23.41], ["Minuet", "loop_mall_beds_alarm_chime", 7.55], ["Gentle Suggestion", "loop_mall_beds_alarm_soft", 8.3], ["Silent Partner", "", 3.07]]

var ringing := -1
var same := false

var _speakers: Array[AudioStreamPlayer3D] = []
var _bodies: Array[Node3D] = []
var _hands: Array[Node3D] = []
var _digits: Array[Label3D] = []
var _handles: Array[Interactable] = []
var _time := 0.0


func _ready() -> void:
	remember()
	add_to_group(&"mall_bed_clocks")
	for i: int in CLOCKS.size():
		var at := Vector3(-1.05 + (i % 4) * 0.7 + (0.35 if i > 3 else 0.0), 1.36 if i < 4 else 0.94, 0.02)
		var body := pivot(at)
		_bodies.append(body)
		_build(i, body)
		words(CLOCKS[i][0], 0.045, at + Vector3(0, -0.02 if i < 4 else 0.012, 0.176), Color("ffe8c8"), "sign").visibility_range_end = 6.0
		var which := i
		_handles.append(handle("", Vector3(0.3, 0.3, 0.26), at + Vector3(0, 0.12, 0), func(_player: Player) -> void: press(which)))
		if not String(CLOCKS[i][1]).is_empty():
			_speakers.append(loop(CLOCKS[i][1], at + Vector3.UP * 0.1, -5.0, 16.0))
		else:
			_speakers.append(null)
	_show()


func capture() -> Variant:
	return same


func restore(state: Variant) -> void:
	same = bool(state)
	_show()


func press(which: int) -> void:
	sound("mall_beds_counter", _bodies[which].position, -8.0, 0.8)
	if which == 6:
		Captions.say(self, "It makes no sound. It just knows.")
		return
	var was := ringing
	stop()
	if was != which:
		set_off(which)


func set_off(which: int) -> void:
	stop()
	ringing = which
	_speakers[which].play()
	_name()


func stop() -> void:
	if ringing >= 0:
		_speakers[ringing].stop()
		_bodies[ringing].rotation = Vector3.ZERO
	ringing = -1
	_name()


## After a nap, one of them is going.
func wake_someone() -> void:
	set_off(randi() % 6)


## They all come round to the same time.
func agree() -> void:
	same = true
	_show()


func _name() -> void:
	for i: int in _handles.size():
		_handles[i].prompt = "Stop it" if i == ringing else "Set off the %s" % CLOCKS[i][0]


func _show() -> void:
	_name()
	for i: int in CLOCKS.size():
		var time: float = 3.07 if same else CLOCKS[i][2]
		var hour := int(time)
		var minute := roundi((time - hour) * 100.0)
		if _digits[i] != null:
			_digits[i].text = "%d:%02d" % [12 if hour % 12 == 0 else hour % 12, minute]
		if _hands[i] != null:
			(_hands[i].get_child(0) as Node3D).rotation.z = -TAU * (hour % 12 + minute / 60.0) / 12.0
			(_hands[i].get_child(1) as Node3D).rotation.z = -TAU * minute / 60.0


func _process(delta: float) -> void:
	if ringing < 0:
		return
	_time += delta
	if ringing in [0, 2, 3]:
		_bodies[ringing].rotation.z = sin(_time * 90.0) * 0.035


func _build(i: int, body: Node3D) -> void:
	var tint: String = ["#1f8a86", "#d86c9c", "#1d1f24", "#6a3a62", "#8a5a3a", "#eaa888", "#e2bda4"][i]
	_hands.append(null)
	_digits.append(null)
	var tool := SurfaceTool.new()
	match i:
		0, 1, 4, 5:
			var face := Vector3(0, 0.115, 0.046)
			var shell: Mesh = Blocks.cylinder_mesh(Vector3(0.18, 0.08, 0.18), tint + " r0.35 m0.2") if i < 2 or i == 5 else Blocks.rounded_mesh(Vector3(0.26, 0.2, 0.08), 0.03, tint + " r0.5")
			var case := part(shell, Vector3(0, 0.115, 0), body)
			if shell is CylinderMesh:
				case.rotation.x = PI / 2.0
			cylinder(0.075, 0.006, face - Vector3(0, 0, 0.004), "#f6efdc r0.5", body).rotation.x = PI / 2.0
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			for tick: int in 12:
				var turn := Basis(Vector3.BACK, TAU * tick / 12.0)
				tool.append_from(Blocks.box_mesh(Vector3(0.004, 0.012, 0.002), "plastic_black"), 0, Transform3D(turn, face + turn * Vector3(0, 0.063, 0)))
			for side: float in [-1.0, 1.0]:
				tool.append_from(Blocks.cylinder_mesh(Vector3(0.016, 0.05, 0.016), "plastic_black"), 0, Transform3D(Basis(Vector3.BACK, side * 0.4), Vector3(side * 0.07, 0.02, 0)))
			tool.set_material(Blocks.material("plastic_black"))
			part(tool.commit(), Vector3.ZERO, body)
			if i == 0:
				for side: float in [-1.0, 1.0]:
					part(Shapes.sphere(Vector3(0.085, 0.05, 0.085), Blocks.material("brass"), 14), Vector3(side * 0.055, 0.225, 0), body).rotation.z = -side * 0.4
			if i == 1: # A comb and a beak.
				for k: int in 3:
					part(Shapes.sphere(Vector3(0.03, 0.055, 0.05), Blocks.material("#c02828 r0.5"), 10), Vector3(0, 0.225 - absf(k - 1) * 0.008, 0.03 - k * 0.03), body)
				lathe([Vector2(0.0, 0.0), Vector2(0.02, 0.0), Vector2(0.0, 0.05)], Vector3(0, 0.165, 0.045), "#f0b040 r0.4", body).rotation.x = PI / 2.0
			var hands := pivot(face + Vector3(0, 0, 0.003), body)
			for long: float in [0.036, 0.056]:
				var arm := pivot(Vector3.ZERO, hands)
				box(Vector3(0.006 if long < 0.05 else 0.004, long, 0.002), Vector3(0, long / 2.0, 0), "plastic_black", arm)
			_hands[i] = hands
		_:
			rounded(Vector3(0.27, 0.12, 0.15), 0.025, Vector3(0, 0.062, 0), tint + " r0.4", body)
			box(Vector3(0.2, 0.07, 0.004), Vector3(0, 0.065, 0.075), "#120608 r0.1", body)
			_digits[i] = words("", 0.07, Vector3(0, 0.065, 0.079), Color(["", "", "ff3020", "f0b040", "", "", "58e0d8"][i]) * 1.3, "terminal", body)
