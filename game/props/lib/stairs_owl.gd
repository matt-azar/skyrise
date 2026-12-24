extends Prop
## One of the two stone owls at the foot of the great stair, a book under one claw.
## SILENCE looks a slightly different way whenever nobody watches. EXCEPTIONS can
## be patted, and hoots; when you look back, one eye is shut.
## tools/assets/lib_stairs_owls.py carves them. They look toward +Z.

const FILE := "res://art/grand_library/stairs/owls.glb"
const TOP := 0.7 ## The plinth's.
const NECK := Vector3(0, 0.93, 0)
const EYE := Vector3(0.098, 0.125, 0.154) ## From the neck.
const NEAR := 16.0
const TURNS: Array[float] = [0.0, 0.32, -0.22, 0.5, -0.45, 0.14, 0.85, -0.75]

@export var words_on_it := ""
@export var bird := "look"

var turned := 0
var winks := false

var _head: Node3D
var _lid: Node3D
var _wait := 4.0
var _owed := false ## Patted, and not yet out of sight.

static var _meshes: Dictionary[String, Mesh] = {}
static var _paint: StandardMaterial3D


func _ready() -> void:
	if _meshes.is_empty():
		var scene := (load(FILE) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_meshes[String(node.name)] = (node as MeshInstance3D).mesh
		scene.free()
		_paint = StandardMaterial3D.new()
		_paint.vertex_color_use_as_albedo = true
		_paint.roughness = 0.9
	# They sit as a pair: each with its book on the outside.
	_stone("body" if bird == "look" else "body_left", Vector3(0, TOP, 0), self)
	_head = pivot(NECK + Vector3.UP * TOP)
	_stone("head", Vector3.ZERO, _head)
	_lid = pivot(Vector3(-EYE.x, EYE.y, EYE.z), _head)
	_lid.rotation.y = -0.36
	ball(0.0585, Vector3.ZERO, "#cbbf9f r0.9", _lid)
	var crease := tube([Vector3(-0.05, -0.012, 0.031), Vector3(-0.025, -0.024, 0.05), Vector3(0, -0.028, 0.0545), Vector3(0.025, -0.024, 0.05), Vector3(0.05, -0.012, 0.031)], 0.0035, "#7d735b r1", _lid)
	crease.visibility_range_end = 12.0
	_lid.hide()
	var carved := words(words_on_it, 0.092, Vector3(0, 0.4, 0.37), Color("6a5d43"), "serif_bold")
	carved.pixel_size = minf(carved.pixel_size, 0.47 / carved.font.get_string_size(words_on_it, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x)
	if bird == "pat":
		handle("Pat the owl", Vector3(0.6, 0.75, 0.6), Vector3(0, TOP + 1.02, 0.1), _pat)
	remember()


func _stone(id: String, at: Vector3, parent: Node3D) -> void:
	part(_meshes[id], at, parent).material_override = _paint


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 1.5
	var camera := get_viewport().get_camera_3d()
	var library := Lanthorn.of(self)
	if camera == null or library == null or camera.global_position.distance_to(global_position) > NEAR:
		return
	if bird == "pat" and not _owed:
		return
	var from := camera.global_position - _head.global_position
	if library.is_any_watched([_head.global_position, _head.to_global(Vector3(0.3, 0.3, 0.1)), _head.to_global(Vector3(-0.3, 0.3, 0.1)), _head.to_global(Vector3(0, 0.15, 0.3))] as Array[Vector3]) and from.length() > 0.2:
		return
	if bird == "pat":
		_owed = false
		winks = not winks
		_show()
	else:
		turn_head()
		_wait = 9.0


## A stone head turns while nobody looks.
func turn_head() -> void:
	turned = (turned + 1 + randi() % (TURNS.size() - 1)) % TURNS.size()
	_show()


func _pat(_player: Player) -> void:
	_owed = true
	_wait = 0.6
	sound("lib_stairs_pat", Vector3(0, TOP + 1.3, 0.2), -8.0, randf_range(0.95, 1.05))
	await get_tree().create_timer(0.55, false).timeout
	sound("lib_stairs_hoot", Vector3(0, TOP + 1.0, 0.2), -9.0, 1.0 if not winks else 0.93)


func _show() -> void:
	_head.rotation.y = TURNS[turned]
	_head.rotation.z = 0.0 if turned != 6 else 0.12
	_lid.visible = winks


func capture() -> Dictionary:
	return {"turned": turned, "winks": winks}


func restore(state: Variant) -> void:
	turned = int((state as Dictionary).get("turned", 0)) % TURNS.size()
	winks = bool((state as Dictionary).get("winks", false))
	_show()
