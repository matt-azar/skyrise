class_name MobyLibraryJonah
extends Prop
## "Jonah Historically Regarded", an automaton with a crank. Each turn shows another
## account of where Jonah was, from the eighty-third chapter. A penny sets it going
## by itself through all of them. tools/assets/moby_jonah.py makes the cabinet and its figures.

const MODEL := "res://art/models/moby_jonah/moby_jonah.gltf"
const SEA := 1.06 ## The height of the stage.
const SUNK := 0.32 ## How far things go down between two accounts.
const RUNS := 7.0 ## Seconds until it has run down after a turn.
const WAIT := 5.2 ## Seconds between accounts while a penny lasts.
## The whale in each account it appears in: where, how far its nose is up, how wide
## its jaw is open, its size, and whether it floats belly up.
const WHALES: Dictionary[int, Array] = {
	0: [Vector3(-0.045, 0.125, 0.0), 0.32, 0.56, 1.0, false],
	1: [Vector3(-0.06, 0.13, 0.0), 0.36, 0.72, 1.0, false],
	3: [Vector3(0.0, 0.085, 0.0), 0.06, 0.16, 1.0, true],
	6: [Vector3(-0.14, 0.13, 0.03), 0.14, 0.0, 0.56, false],
}

var shown := 0

var _model: Node3D
var _whale: Node3D
var _jaw: Node3D
var _tail: Node3D
var _boat: Node3D
var _jaw_at: Vector3
var _scenes: Array[Node3D] = []
var _riders: Array[Node3D] = [] # What each account has aboard the whale, or null.
var _waves: Array[Node3D] = []
var _crank: Node3D
var _title: Label3D
var _tween: Tween
var _rise := 1.0 # 0 while everything is below the waves.
var _life := 0.0 # How strongly the works run, from 0 to 1.
var _clock := 0.0
var _pennyworth := 0 # Accounts still paid for.
var _wait := 0.0


func _ready() -> void:
	remember()
	set_process(false)
	_model = (load(MODEL) as PackedScene).instantiate() as Node3D
	for i: int in 4:
		_waves.append(_take("Wave%d" % (i + 1), self))
	part((_model.get_node(^"moby_jonah") as MeshInstance3D).mesh, Vector3.ZERO)
	_take("Glass", self).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_crank = _take("Crank", self)
	_whale = pivot(Vector3.ZERO)
	_take("Whale", _whale)
	_jaw = _take("Jaw", _whale)
	_jaw_at = _jaw.position
	_tail = _take("Tail", _whale)
	_boat = _take("Boat", self)
	for i: int in MobyLibraryShapes.words().jonah.size():
		_scenes.append(pivot(Vector3.ZERO))
		_riders.append(null)
	_furnish()
	_model.free()
	Blocks.light_from_probes(self)
	_title = words("", 0.021, Vector3(0, 0.887, 0.2675), Color("201810"), "serif_bold")
	_title.shaded = true
	lamp(Vector3(0, 1.4, 0.15), Color("ffc98a"), 0.4, 0.95)
	handle("Turn the crank", Vector3(1.0, 0.95, 0.4), Vector3(0.05, 1.15, 0.12), func(_player: Player) -> void:
		_pennyworth = 0
		turn())
	handle("Put in a penny", Vector3(0.12, 0.09, 0.07), Vector3(0.3, 0.887, 0.33), func(_player: Player) -> void: pay())
	_show(false)


func capture() -> Variant:
	return shown


func restore(state: Variant) -> void:
	shown = int(state) % _scenes.size()
	_show(false)


func turn() -> void:
	if _tween != null and _tween.is_running():
		return
	sound("moby_library_crank", _crank.position, -6.0)
	_life = 1.0
	_wait = WAIT
	set_process(true)
	_tween = create_tween().set_parallel()
	_tween.tween_property(_crank, "rotation:x", _crank.rotation.x + TAU, 1.1)
	_tween.tween_property(self, "_rise", 0.0, 0.45).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(func() -> void:
		shown = (shown + 1) % _scenes.size()
		_show(true)).set_delay(0.48)
	_tween.tween_property(self, "_rise", 1.0, 0.6).from(0.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.5)


## The works run through every account once.
func pay() -> void:
	if _pennyworth > 0:
		return
	sound("moby_chapel_coin", Vector3(0.3, 0.88, 0.26), -8.0)
	_pennyworth = _scenes.size()
	_wait = 0.7
	set_process(true)


func _process(delta: float) -> void:
	_life = move_toward(_life, 0.0, delta / RUNS)
	if _pennyworth > 0:
		_wait -= delta
		if _wait <= 0.0:
			_pennyworth -= 1
			turn()
	_clock += delta * lerpf(0.4, 1.0, _life)
	_pose()
	if _life <= 0.0 and _pennyworth == 0:
		set_process(false)


## Puts the account in `shown` on the stage.
func _show(aloud: bool) -> void:
	var said: Array = MobyLibraryShapes.words().jonah[shown]
	_title.text = String(said[0]).to_upper()
	for i: int in _scenes.size():
		_scenes[i].visible = i == shown
		if _riders[i] != null:
			_riders[i].visible = i == shown
	_whale.visible = WHALES.has(shown)
	_boat.visible = shown in [0, 3]
	if aloud:
		Captions.say(self, "“%s”" % said[1], 6.0)
	else:
		_rise = 1.0
	_pose()


## Where everything stands at this moment.
func _pose() -> void:
	var swell := smoothstep(0.0, 1.0, _life)
	for i: int in _waves.size(): # Each row goes round on a cam of its own.
		var turned := _clock * (2.3 - i * 0.2) + i * 1.9
		_waves[i].position = Vector3(sin(turned) * 0.017, cos(turned) * 0.008 - 0.004, 0) * swell * (1.0 if i % 2 == 0 else -1.0)
	var down := (_rise - 1.0) * SUNK
	var bob := sin(_clock * 1.9) * swell
	var stage := _scenes[shown]
	stage.position = Vector3(0, SEA + down + bob * 0.007, 0)
	stage.rotation = Vector3(0, 0, cos(_clock * 1.7) * 0.05 * swell)
	_boat.position = Vector3(-0.215, SEA + 0.105 + down + sin(_clock * 2.3 + 1.0) * 0.01 * swell, -0.04)
	_boat.rotation = Vector3(0, 0.3, 0.1 + sin(_clock * 2.3) * 0.13 * swell)
	if not WHALES.has(shown):
		return
	var how: Array = WHALES[shown]
	var dead: bool = how[4]
	_whale.position = (how[0] as Vector3) + Vector3(0, SEA + down + bob * 0.013, 0)
	_whale.rotation = Vector3(PI if dead else 0.0, 0, float(how[1]) + (0.02 if dead else 0.06) * cos(_clock * 1.9) * swell - (1.0 - _rise) * 0.5)
	_whale.scale = Vector3.ONE * float(how[3])
	_jaw.rotation.z = -float(how[2]) * (1.0 - (0.0 if dead else 0.22) * (0.5 + 0.5 * sin(_clock * 2.7)) * swell)
	_tail.rotation.z = (0.0 if dead else 0.8) + sin(_clock * 2.4) * (0.0 if dead else 0.45) * swell


## One of the model's parts, with a parent of its own.
func _take(id: String, parent: Node3D, at := Vector3.INF, turned := Vector3.ZERO, size := 1.0) -> MeshInstance3D:
	var from := _model.get_node(NodePath(id)) as MeshInstance3D
	var made := part(from.mesh, from.position if at == Vector3.INF else at, parent)
	made.name = id
	made.rotation = turned
	made.scale = Vector3.ONE * size
	return made


func _aboard(i: int, parent: Node3D, at: Vector3) -> Node3D:
	_riders[i] = pivot(at, parent)
	return _riders[i]


func _furnish() -> void:
	# In its jaw, which they ride up and down.
	var mouth := _aboard(0, _jaw, Vector3(0.155, 0.002, 0))
	mouth.rotation.z = 0.2
	_take("Jonah", mouth, Vector3.ZERO, Vector3(0, 0.55, 0), 0.92)
	var table := _aboard(1, _jaw, Vector3(0.15, 0.008, 0))
	table.rotation.z = 0.34
	_take("Whist", table, Vector3.ZERO, Vector3(0, 0.4, 0), 0.95)
	_take("Tooth", _scenes[2], Vector3(-0.02, 0.035, 0.0), Vector3(0, 0, 0), 1.35)
	_take("Jonah", _scenes[3], Vector3(0.0, 0.105, 0.005), Vector3(0, 0.3, 0), 1.05)
	_take("Vessel", _scenes[4], Vector3(-0.03, -0.012, 0.0), Vector3(0, -0.12, 0), 1.2)
	_take("Bag", _scenes[5], Vector3(-0.01, 0.075, 0.0), Vector3(0, -0.15, 0.08), 1.25)
	_take("Sitter", _scenes[5], Vector3(-0.02, 0.135, 0.0), Vector3(0, 1.1, 0.05), 1.2)
	_take("Stand", _scenes[6], Vector3(0.155, -0.005, -0.02))
	var world := SphereMesh.new()
	world.radius = 0.095
	world.height = 0.19
	world.radial_segments = 32
	world.rings = 16
	var map := StandardMaterial3D.new()
	map.albedo_texture = load("res://art/textures/moby_library/globe.jpg") as Texture2D
	world.material = map
	part(world, Vector3(0.155, 0.15, -0.02), _scenes[6]).rotation = Vector3(-0.45, 1.75, 0)
	_take("Sitter", _aboard(6, _whale, Vector3(0.0, 0.048, 0)), Vector3.ZERO, Vector3(0, 1.3, 0), 1.35)
