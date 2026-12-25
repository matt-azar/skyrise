class_name HospitalSurgeryScreen
extends Prop
## The glazed partition between the scrub side and the operating side, with the light
## over its doorway that says QUIET, the great lamp's switch, and the loudspeaker Dr.
## Amsel talks through. It notices who has washed. The scrub side is at +z.


var _voice: Voice
var _lit: MeshInstance3D
var _words: Array[Label3D] = []
var _is_quiet := false
var _was_inside := false
var _greeted := false


func _ready() -> void:
	_lit = part(null, Vector3(0, 2.62, 0))
	for side: float in [-1.0, 1.0]:
		var label := words("QUIET", 0.105, Vector3(0, 2.615, side * 0.0785), Color("17307f"), "sign")
		label.rotation.y = 0.0 if side > 0.0 else PI
		_words.append(label)
	_voice = Voice.add_to(self, Vector3(-1.25, 2.72, -0.1), 2.0)
	_voice.earshot = 14.0
	handle("Switch the operating lamp", Vector3(0.12, 0.16, 0.1), Vector3(-0.93, 1.32, -0.12), func(_player: Player) -> void:
		var lamp := HospitalSurgery.other(self, "Lamp") as HospitalSurgeryLamp
		if lamp != null:
			lamp.switch_over())
	handle("Call Dr. Amsel", Vector3(0.24, 0.24, 0.1), Vector3(-1.25, 1.42, -0.12), func(_player: Player) -> void: _ask())
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.timeout.connect(_look)
	add_child(timer)
	timer.start()
	_show()


## Says one of the lines in data/voices/hospital_surgery.json.
static func speak(from: Node, id: String) -> void:
	var screen := HospitalSurgery.other(from, "Screen") as HospitalSurgeryScreen
	if screen != null:
		screen.say(id)


func say(id: String) -> void:
	_voice.speak(HospitalSurgery.VOICE + id)


func hush() -> void:
	if _voice.is_speaking():
		_voice.quiet()


func is_quiet() -> bool:
	return _is_quiet


## How ready the visitor is: 0 not at all, up to 4 washed, gowned, capped and gloved.
func readiness() -> int:
	var much := 0
	for what: String in ["scrubbed", "gown", "cap", "gloves"]:
		much += 1 if bool(HospitalSurgery.recall(self, what, false)) else 0
	return much


func _ask() -> void:
	sound("hospital_surgery_switch", Vector3(-1.25, 1.42, -0.1), -14.0)
	var patient := HospitalSurgery.other(self, "Pemberton") as HospitalSurgeryPemberton
	if patient == null:
		return
	if patient.is_well():
		say("finished")
		return
	for id: String in HospitalSurgeryPemberton.ORDER:
		if not patient.done.has(id):
			say(id)
			return


## Twice a second: is somebody coming through, and have they washed?
func _look() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var at := to_local(player.global_position)
	var near := absf(at.x) < 5.5 and absf(at.z) < 6.0 and absf(at.y) < 2.0
	if not near:
		_greeted = false
		_was_inside = false
		return
	var inside := at.z < -0.2
	if inside and not _was_inside and not _greeted and player.station == null:
		_greeted = true
		_greet()
	_was_inside = inside
	_show()


func _greet() -> void:
	var ready_for := readiness()
	say("scrubbed_all" if ready_for == 4 else "scrubbed" if bool(HospitalSurgery.recall(self, "scrubbed", false)) else "unscrubbed")
	if ready_for == 0:
		return
	# The room noticed: the lamp comes up, the clock starts.
	var lamp := HospitalSurgery.other(self, "Lamp") as HospitalSurgeryLamp
	if lamp != null and not lamp.on:
		lamp.switch_over()
	var clocks := HospitalSurgery.other(self, "Clocks") as HospitalSurgeryClocks
	if clocks != null and not clocks.is_running(0):
		clocks.toggle(0)


func _show() -> void:
	var patient := HospitalSurgery.other(self, "Pemberton") as HospitalSurgeryPemberton
	var now := bool(HospitalSurgery.recall(self, "scrubbed", false)) or (patient != null and not patient.active.is_empty())
	if now == _is_quiet and _lit.mesh != null:
		return
	if now and _lit.mesh != null:
		sound("hospital_surgery_switch", _lit.position, -14.0)
	_is_quiet = now
	_lit.mesh = Blocks.rounded_mesh(Vector3(0.62, 0.2, 0.15), 0.012, "#ffe2a4 r0.3 g1.6" if now else "#c9c3b0 r0.35")
	for label: Label3D in _words:
		label.modulate = Color("17307f") if now else Color("8f8a7c")
