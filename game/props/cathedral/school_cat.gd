class_name CathedralSchoolCat
extends Prop
## The library's cat, asleep. It is always somewhere warm or in the way, and nobody
## sees it move. The prop stands at the storey's middle, so its places are the plan's.

## Where it sleeps, and which way round.
const PLACES: Array[Vector3] = [Vector3(1.0, 0.775, -8.22), Vector3(-2.1, 2.35, -12.2), Vector3(-3.12, 0.12, -5.42), Vector3(4.15, 0.53, -13.5)]
const TURNS: Array[float] = [95.0, 20.0, 170.0, 60.0]

var place := 0

var _body: Node3D
var _purr: AudioStreamPlayer3D
var _time := 0.0
var _purring := 0.0
var _strokes := 0


func _ready() -> void:
	remember()
	_body = pivot(Vector3.ZERO)
	var model := (load("res://art/models/rome_street_cat/rome_street_cat.glb") as PackedScene).instantiate() as Node3D
	_body.add_child(model)
	var coat := StandardMaterial3D.new() # Its colors are in its points. This one is grayer.
	coat.vertex_color_use_as_albedo = true
	coat.vertex_color_is_srgb = true
	coat.albedo_color = Color(0.55, 0.62, 0.78)
	coat.roughness = 0.95
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		mesh.material_override = coat
	handle("Stroke the cat", Vector3(0.44, 0.24, 0.4), Vector3(0, 0.1, 0), func(_player: Player) -> void: stroke(), _body)
	_purr = loop("loop_rome_street_purr", Vector3(0, 0.1, 0), -8.0, 5.0, _body)
	_go(0)


func _go(to: int) -> void:
	place = to % PLACES.size()
	_body.position = PLACES[place]
	_body.rotation.y = deg_to_rad(TURNS[place])
	_purr.stop()


func stroke() -> void:
	_purring = 7.0
	if not _purr.playing:
		_purr.play()
	var said: Array = CathedralSchoolKit.words().cat
	Captions.say(self, said[_strokes % said.size()])
	_strokes += 1
	if _strokes % 3 == 0:
		_wander()


func _wander() -> void:
	var here := Cathedral.of(self)
	if here == null:
		return
	await get_tree().create_timer(12.0, false).timeout
	await here.when_unseen(self, PLACES[place] + Vector3.UP * 0.1, func() -> void: _go(place + 1))


func _process(delta: float) -> void:
	if _purring <= 0.0:
		return
	_time += delta
	_purring -= delta
	var breath := sin(_time * 1.9)
	_body.scale = Vector3(1.0 + breath * 0.008, 1.0 + breath * 0.022, 1.0 + breath * 0.012)
	if _purring <= 0.0:
		_purr.stop()


func capture() -> Variant:
	return place


func restore(state: Variant) -> void:
	_go(int(state))
