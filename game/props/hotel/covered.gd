class_name HotelCovered
extends HotelStory
## Something under a dust sheet in 2503. Pull the sheet off to see what.

## "rocker", "bust" or "lamp".
@export var what := "rocker"
@export var covers: Array = [0.7, 1.0, 0.9]
## Where the sheet ends up.
@export var falls_to: Array = [0, 0, 0.9]

const FINDINGS := {
	"rocker": "A rocking chair. It has only just stopped.",
	"bust": "A bust of somebody. The name has been polished off.",
	"lamp": "A street lamp. It has been on the whole time.",
}

var pulled := false
var size := Vector3.ONE
var lands := Vector3.ZERO

var _sheet: MeshInstance3D
var _heap: MeshInstance3D
var _handle: Interactable
var _rocker: Node3D
var _swing := 0.0
var _clock := 0.0
var _light: OmniLight3D
var _snow: CPUParticles3D


func _ready() -> void:
	size = Vector3(covers[0], covers[1], covers[2])
	lands = Vector3(falls_to[0], falls_to[1], falls_to[2])
	match what:
		"rocker":
			_rocker = pivot(Vector3.ZERO)
			thing("res://art/models/Rockingchair_01/Rockingchair_01.gltf", Vector3.ZERO, 0.0, 1.0, _rocker)
		"lamp":
			_light = lamp(Vector3(0, 1.98, 0), Color("ffd9a0"), 1.6, 4.0)
			_add_snow()
	_sheet = part(drape(size, Blocks.material("hotel_linen")), Vector3.ZERO)
	_heap = part(drape(Vector3(0.55, 0.13, 0.4), Blocks.material("hotel_linen"), 3), lands)
	_handle = handle("Pull off the sheet", size + Vector3(0.12, 0.05, 0.12), Vector3(0, size.y / 2.0, 0), func(_by: Player) -> void: pull())
	begin_story()
	set_process(false)
	_show_kept()


## A cloth over a rounded box, with folds that widen toward the floor.
static func drape(over: Vector3, material: Material, folds := 11) -> ArrayMesh:
	const AROUND := 72
	const DOWN: Array[Vector3] = [Vector3(0, 0, 0), Vector3(0, 0.55, 0), Vector3(0.01, 0.86, 0), Vector3(0.05, 0.99, 0.004), Vector3(0.2, 1.03, 0.012), Vector3(0.55, 1.08, 0.028), Vector3(1.0, 1.15, 0.05)]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	tool.set_smooth_group(0)
	var rings: Array[PackedVector3Array] = []
	for level: Vector3 in DOWN:
		var ring := PackedVector3Array()
		for i: int in AROUND:
			var angle := TAU * i / AROUND
			var way := Vector2(cos(angle), sin(angle))
			var reach := 1.0 / pow(pow(absf(way.x), 4.0) + pow(absf(way.y), 4.0), 0.25)
			var fold := (sin(angle * folds + 0.6) + 0.5 * sin(angle * (folds + 6) + 1.9)) * level.z
			var out := Vector2(over.x, over.z) / 2.0 * reach * level.y + Vector2.ONE * fold
			ring.append(Vector3(way.x * out.x, over.y * (1.0 - level.x) + 0.012 * sin(angle * 3.0) * (1.0 - level.x) * level.y, way.y * out.y))
		rings.append(ring)
	for r: int in rings.size() - 1:
		for i: int in AROUND:
			var next := (i + 1) % AROUND
			for point: Vector3 in [rings[r][i], rings[r + 1][next], rings[r][next], rings[r][i], rings[r + 1][i], rings[r + 1][next]] as Array[Vector3]:
				tool.add_vertex(point)
	tool.generate_normals()
	return tool.commit()


func _add_snow() -> void:
	_snow = CPUParticles3D.new()
	_snow.amount = 26
	_snow.lifetime = 5.0
	_snow.position = Vector3(0, 2.3, 0)
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow.emission_box_extents = Vector3(0.45, 0.02, 0.45)
	_snow.direction = Vector3.DOWN
	_snow.spread = 12.0
	_snow.gravity = Vector3.ZERO
	_snow.initial_velocity_min = 0.36
	_snow.initial_velocity_max = 0.46
	_snow.mesh = Shapes.sphere(Vector3.ONE * 0.013, Blocks.material("#f4f8ff r0.9 g0.5"), 6)
	_snow.visibility_range_end = 9.0
	_snow.emitting = false
	add_child(_snow)


func pull() -> void:
	if pulled:
		return
	pulled = true
	kept["pulled"] = true
	_handle.enabled = false
	_handle.collision_layer = 0
	sound("hotel_sheet", Vector3(0, size.y, 0), -6.0)
	var fall := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(_sheet, "position", lands, 0.75)
	fall.tween_property(_sheet, "scale", Vector3(0.6, 0.12, 0.5), 0.75)
	fall.chain().tween_callback(func() -> void:
		_show_kept()
		if _rocker != null:
			_swing = 0.16
			set_process(true))
	Captions.say(self, FINDINGS[what])


func _show_kept() -> void:
	pulled = bool(kept.get("pulled", false))
	_sheet.visible = not pulled
	_heap.visible = pulled
	_handle.enabled = not pulled
	_handle.collision_layer = Interactable.LAYER if not pulled else 0
	if _light != null: # Even covered, it glows a little through the cloth.
		_light.light_energy = 1.7 if pulled else 0.45
	if _snow != null:
		_snow.emitting = pulled and inside


func _entered(_visit: bool) -> void:
	_show_kept()
	if _rocker != null and pulled:
		_swing = 0.1
		set_process(true)


func _left() -> void:
	set_process(false)
	if _snow != null:
		_snow.emitting = false


func _process(delta: float) -> void:
	_clock += delta
	_swing *= exp(-delta * 0.09)
	_rocker.rotation.x = _swing * sin(_clock * 2.4)
	if _swing < 0.004:
		set_process(false)
