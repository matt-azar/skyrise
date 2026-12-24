class_name RomeStreetCat
extends Prop
## The street's cat, asleep. It has three places to sleep and is always in one of them,
## though nobody has seen it walk.

## Where it sleeps, from the first place, and which way round.
const PLACES: Array[Vector3] = [Vector3(0, 0.952, 0.02), Vector3(-1.95, 0.912, -9.27), Vector3(-5.7, 0.815, -24.52)]
const TURNS: Array[float] = [95.0, 80.0, 30.0]

var place := 0

var _body: Node3D
var _use: Interactable
var _purr: AudioStreamPlayer3D
var _time := 0.0
var _purring := 0.0
var _strokes := 0


func _ready() -> void:
	remember()
	_body = pivot(Vector3.ZERO)
	var model := (load("res://art/models/rome_street_cat/rome_street_cat.glb") as PackedScene).instantiate() as Node3D
	_body.add_child(model)
	var coat := StandardMaterial3D.new() # Its colors are in its points.
	coat.vertex_color_use_as_albedo = true
	coat.vertex_color_is_srgb = true
	coat.roughness = 0.95
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		mesh.material_override = coat
	_use = handle("Stroke the cat", Vector3(0.44, 0.24, 0.4), Vector3(0, 0.1, 0), func(_player: Player) -> void: stroke(), _body)
	_purr = loop("loop_rome_street_purr", Vector3(0, 0.1, 0), -8.0, 5.0, _body)
	_go(place)


func _go(to: int) -> void:
	place = to % PLACES.size()
	_body.position = PLACES[place]
	_body.rotation.y = deg_to_rad(TURNS[place])
	_purr.stop()


func stroke() -> void:
	_purring = 7.0
	_strokes += 1
	if not _purr.playing:
		_purr.play()
	Captions.say(self, ["It purrs without waking up.", "One ear turns to see who it is, and turns back.", "It has decided you may stay."][(_strokes - 1) % 3])
	if _strokes % 3 == 0:
		_wander()


func _wander() -> void:
	var rome := Rome.of(self)
	if rome == null:
		return
	await get_tree().create_timer(20.0, false).timeout
	await rome.when_unseen(self, PLACES[place] + Vector3.UP * 0.1, func() -> void: _go(place + 1))


func _process(delta: float) -> void:
	_time += delta
	var breath := sin(_time * 1.9)
	_body.scale = Vector3(1.0 + breath * 0.008, 1.0 + breath * 0.022, 1.0 + breath * 0.012)
	if _purring > 0.0:
		_purring -= delta
		if _purring <= 0.0:
			_purr.stop()


func capture() -> Variant:
	return place


func restore(state: Variant) -> void:
	_go(int(state))
