class_name LabSaucerSignals
extends Node3D
## Eight faint signals over real places in the city. Each is a thread of light with a tone
## of its own. Come close and it answers, and then stays lit for good.

signal answered(id: String)

const REACH := 55.0 ## How near the craft, or the foot of its beam, has to come.
const HEARD := 750.0
const PLACES: Array[Dictionary] = [
	{"id": "fountain", "at": Vector3(262, 0, -1165), "tall": 120.0, "pitch": 1.0, "line": "Bethesda Fountain. The angel has been holding out a hand all this time."},
	{"id": "castle", "at": Vector3(94, 0, -1770), "tall": 130.0, "pitch": 1.125, "line": "Belvedere Castle. A weather station. It puts you down as a light breeze."},
	{"id": "opera", "at": Vector3(-597, 0, -506), "tall": 170.0, "pitch": 1.25, "line": "Lincoln Center. Somebody has been holding this note for you."},
	{"id": "pier", "at": Vector3(-1376, 0, 918), "tall": 120.0, "pitch": 0.75, "line": "The piers. Ships left from here. The piers still wait up."},
	{"id": "square", "at": Vector3(27, 0, 983), "tall": 210.0, "pitch": 1.5, "line": "Times Square. It says hello in every color it has."},
	{"id": "clock", "at": Vector3(931, 0, 1160), "tall": 200.0, "pitch": 1.40625, "line": "Grand Central. The departure clocks run a minute fast, to be kind."},
	{"id": "tram", "at": Vector3(1426, 0, -211), "tall": 150.0, "pitch": 1.6875, "line": "The island tram. It goes out, and then it comes back."},
	{"id": "mast", "at": Vector3(502, 377, 1921), "tall": 90.0, "pitch": 2.0, "line": "The Empire State Building. The mast on top was put there to moor visitors."},
]

var volume := 0.0 ## Of the nearest one still unanswered, for tests.

var _threads := MultiMesh.new()
var _look := ShaderMaterial.new()
var _voice := AudioStreamPlayer.new()
var _burst: Array[float] = []
var _lab: SecretLab


static func finds(lab: SecretLab) -> Array:
	return (lab.memory.get("saucer", {}) as Dictionary).get("finds", []) if lab != null else []


static func is_found(lab: SecretLab, id: String) -> bool:
	return id in finds(lab)


func _ready() -> void:
	name = "Signals"
	_lab = SecretLab.of(self)
	_look.shader = load("res://game/props/secret_lab/saucer_thread.gdshader")
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	box.subdivide_height = 12
	box.material = _look
	_threads.transform_format = MultiMesh.TRANSFORM_3D
	_threads.use_custom_data = true
	_threads.mesh = box
	_threads.instance_count = PLACES.size()
	for i: int in PLACES.size():
		var tall: float = PLACES[i].tall
		_threads.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(0.9, tall, 0.9)), (PLACES[i].at as Vector3) + Vector3(0, tall / 2.0, 0)))
		_burst.append(0.0)
		_mark(i)
	var node := MultiMeshInstance3D.new()
	node.multimesh = _threads
	node.layers = City.OUTDOORS
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-1500, 0, -1900), Vector3(3100, 520, 4000))
	add_child(node)
	_voice.stream = Sounds.stream("loop_lab_saucer_thread")
	_voice.volume_linear = 0.0
	add_child(_voice)


func _mark(i: int) -> void:
	_threads.set_instance_custom_data(i, Color(1.0 if is_found(_lab, PLACES[i].id) else 0.0, i * 0.37, _burst[i], 0.0))


func tick(delta: float, at: Vector3, foot: Vector3, beaming: bool) -> void:
	var nearest := INF
	var which := -1
	for i: int in PLACES.size():
		if _burst[i] > 0.0:
			_burst[i] = maxf(_burst[i] - delta / 5.0, 0.0)
			_mark(i)
		if is_found(_lab, PLACES[i].id):
			continue
		var there: Vector3 = PLACES[i].at
		var from := there.y
		var up := clampf(at.y, from, from + float(PLACES[i].tall))
		var away := at.distance_to(Vector3(there.x, up, there.z))
		if away < REACH or (beaming and Vector2(foot.x - there.x, foot.z - there.z).length() < REACH * 0.7 and foot.y >= from - 20.0):
			find(i)
			continue
		if away < nearest:
			nearest = away
			which = i
	volume = pow(clampf(1.0 - nearest / HEARD, 0.0, 1.0), 1.6) if which >= 0 else 0.0
	_voice.volume_linear = lerpf(_voice.volume_linear, volume * 0.5, 1.0 - exp(-2.0 * delta))
	if which >= 0:
		_voice.pitch_scale = PLACES[which].pitch
	if _voice.playing != (_voice.volume_linear > 0.002):
		_voice.playing = _voice.volume_linear > 0.002


func find(i: int) -> void:
	var id: String = PLACES[i].id
	if _lab != null:
		var kept: Dictionary = _lab.memory.get_or_add("saucer", {})
		(kept.get_or_add("finds", []) as Array).append(id)
	_burst[i] = 1.0
	_mark(i)
	Captions.say(self, PLACES[i].line, 6.0)
	answered.emit(id)


func quiet() -> void:
	_voice.stop()
	_voice.volume_linear = 0.0
	volume = 0.0
