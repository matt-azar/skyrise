class_name RomeCapitolLion
extends Prop
## "Against the Capitol I met a lion, / Who glared upon me, and went surly by." A bronze
## lion's head on one of three empty shields. It is never on the same one for long.
## The origin is the room's own, so that the shields can be anywhere in it.

const SHIELDS: Array[Transform3D] = [
	Transform3D(Basis.IDENTITY, Vector3(-7.02, 1.16, -9.62)),
	Transform3D(Basis.IDENTITY, Vector3(7.02, 1.16, -9.62)),
	Transform3D(Basis(Vector3(-1.3, 0, 0), Vector3(0, 1.3, 0), Vector3(0, 0, -1.3)), Vector3(0, 5.2, -5.2)),
]
const TIRES := 40.0 # Seconds on one shield, if nobody meets its eye.
const HEAD := 1.45

var place := 0
var met := 0

var _head: Node3D
var _eyes: Array[MeshInstance3D] = []
var _fire: StandardMaterial3D
var _gaze: Interactable
var _voice: Voice
var _waited := 0.0
var _wants_to_go := false


func _ready() -> void:
	for shield: Transform3D in SHIELDS:
		var disc := pivot(Vector3.ZERO)
		disc.transform = shield
		var outline: Array[Vector2] = [Vector2(0.36, 0), Vector2(0.37, 0.02), Vector2(0.34, 0.045), Vector2(0.31, 0.03), Vector2(0.06, 0.05), Vector2(0, 0.055)]
		lathe(outline, Vector3.ZERO, RomeCapitol.BRONZE, disc).rotation.x = PI / 2.0
	_head = (load("res://art/models/lion_head/lion_head.gltf") as PackedScene).instantiate() as Node3D
	add_child(_head)
	Blocks.light_from_probes(_head)
	_fire = StandardMaterial3D.new()
	_fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fire.albedo_color = Color.BLACK
	for side: float in [-1.0, 1.0]:
		var eye := part(Shapes.sphere(Vector3.ONE * 0.016, _fire, 8), Vector3(0.037 * side, 0.302, 0.041), _head)
		_eyes.append(eye)
	_gaze = handle("Meet its eye", Vector3(0.6, 0.6, 0.24), Vector3.ZERO, _meet)
	_voice = Voice.add_to(self)
	remember()
	_put(place)
	var clock := Timer.new()
	clock.wait_time = 0.5
	clock.autostart = true
	clock.timeout.connect(_tick)
	add_child(clock)


func _meet(_player: Player) -> void:
	RomeCapitol.allow(_gaze, false)
	met += 1
	_glare(1.0, 1.6)
	RomeCapitol.saw(self, "lion", _voice)
	await get_tree().create_timer(3.0, false).timeout
	_wants_to_go = true


func _glare(to: float, seconds: float) -> void:
	create_tween().tween_property(_fire, ^"albedo_color", Color(1.0, 0.55, 0.12) * to, seconds)


## Moves on once neither where it is nor where it is going can be seen.
func _tick() -> void:
	_waited += 0.5
	if not _wants_to_go and _waited < TIRES:
		return
	var rome := Rome.of(self)
	if rome == null:
		return
	var next := (place + 1) % SHIELDS.size()
	if not rome.is_watched(to_global(SHIELDS[place].origin)) and not rome.is_watched(to_global(SHIELDS[next].origin)):
		_put(next)


func _put(now: int) -> void:
	place = now
	_waited = 0.0
	_wants_to_go = false
	_fire.albedo_color = Color.BLACK
	var shield := SHIELDS[place]
	_head.transform = shield * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * HEAD), Vector3(0, -0.27, 0.14))
	_gaze.position = shield * Vector3(0, 0, 0.16)
	RomeCapitol.allow(_gaze, place < 2) # The third is over the door.
	_voice.position = _gaze.position


func capture() -> Dictionary:
	return {"place": place, "met": met}


func restore(state: Dictionary) -> void:
	met = int(state.get("met", 0))
	_put(clampi(int(state.get("place", 0)), 0, 2))
