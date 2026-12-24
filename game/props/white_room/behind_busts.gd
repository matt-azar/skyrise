extends Prop
## Forty identical busts on a shelf. One is turned away. Turned back, it is
## another one that is turned away, once nobody looks.

const COLUMNS := 10
const ROWS := 4
const STEP := Vector2(0.39, 0.585)
const SCALE := 0.94
const SAID: Array[String] = [
	"It looks like the others again.",
	"Now they all look the same way. You are fairly sure they are looking at the door.",
	"Forty. One of them was turned when you came in. It was not this one.",
	"This one is colder than the rest.",
	"Forty faces. They only ever saw one, and made certain.",
]

var turned := 23
var helped := 0

var _busts: Array[MeshInstance3D] = []
var _handle: Interactable
var _waiting := false


func _ready() -> void:
	remember()
	var scene := (load("res://art/models/marble_bust_01/marble_bust_01.gltf") as PackedScene).instantiate()
	var pattern := scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	for i: int in COLUMNS * ROWS:
		var bust := part(pattern.mesh, _place(i) + Vector3.UP * 0.0283 * SCALE)
		bust.scale = Vector3.ONE * SCALE
		bust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bust.lod_bias = 0.6
		bust.visibility_range_end = 24.0
		_busts.append(bust)
	scene.free()
	_handle = handle("Turn it back", Vector3(0.36, 0.52, 0.3), Vector3.ZERO, _turn_back)
	_handle.name = "Turned"
	handle("Count them", Vector3(COLUMNS * STEP.x, ROWS * STEP.y, 0.04), Vector3(0, 0.12 + ROWS * STEP.y / 2.0, -0.02), func(_player: Player) -> void:
		Captions.say(self, "Forty. You count again. Forty.", 3.5)).name = "Count"
	_pose()


func capture() -> Variant:
	return {"turned": turned, "helped": helped}


func restore(state: Variant) -> void:
	turned = clampi(int((state as Dictionary).get("turned", 23)), 0, _busts.size() - 1)
	helped = int((state as Dictionary).get("helped", 0))
	_pose()


func _place(i: int) -> Vector3:
	return Vector3((i % COLUMNS - (COLUMNS - 1) / 2.0) * STEP.x, 0.14 + i / COLUMNS * STEP.y, 0.02)


func _pose() -> void:
	for i: int in _busts.size():
		_busts[i].rotation.y = PI if i == turned else 0.0
	_handle.position = _place(turned) + Vector3(0, 0.25, 0.02)
	_handle.enabled = true


func _turn_back(_player: Player) -> void:
	if _waiting:
		return
	_waiting = true
	_handle.enabled = false
	sound("museum_off_thud", _place(turned), -18.0, 1.3)
	_busts[turned].create_tween().tween_property(_busts[turned], "rotation:y", TAU, 1.4).set_trans(Tween.TRANS_SINE)
	fact("white_room_bust")
	Captions.say(self, SAID[helped % SAID.size()], 4.5)
	helped += 1
	await get_tree().create_timer(3.0, false).timeout
	var room := WhiteRoom.of(self)
	if room != null:
		var next := posmod(turned * 7 + 11 + helped, _busts.size())
		if next == turned:
			next = posmod(next + 1, _busts.size())
		# Both the shelf's ends have to be out of sight.
		while is_inside_tree() and (room.is_watched(to_global(Vector3(-1.7, 1.2, 0.1))) or room.is_watched(to_global(Vector3(1.7, 1.2, 0.1))) or room.is_watched(to_global(_place(next) + Vector3(0, 0.2, 0.1)))):
			await get_tree().create_timer(0.4, false).timeout
		if not is_inside_tree():
			return
		turned = next
		_pose()
	_waiting = false
