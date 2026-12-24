class_name HotelStory
extends Prop
## Base for what the hotel's guests left in their rooms. It keeps its state in
## `kept` and notices the player coming into and leaving one room.

const LOOK_SECONDS := 0.4
const PICTURES := "res://art/textures/hotel/"

## The guest room this belongs to, such as "2404".
@export var number := ""

var kept: Dictionary = {}
var inside := false

var _left_at := -100000


## Call from _ready, after making the parts.
func begin_story() -> void:
	remember()
	var timer := Timer.new()
	timer.wait_time = LOOK_SECONDS
	timer.autostart = true
	timer.timeout.connect(_look)
	add_child(timer)


func capture() -> Variant:
	return kept


func restore(state: Variant) -> void:
	kept = (state as Dictionary).duplicate(true)
	_show_kept()


## Makes the parts agree with `kept`, at once.
func _show_kept() -> void:
	pass


## The player came in. `visit` is false if they only stepped out for a moment.
func _entered(_visit: bool) -> void:
	pass


func _left() -> void:
	pass


func count(id: String) -> int:
	return int(kept.get(id, 0))


## Adds one and gives the new number.
func tally(id: String) -> int:
	kept[id] = count(id) + 1
	return count(id)


func player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


## A place in this prop, seen by the player right now?
func watched(at := Vector3.ZERO) -> bool:
	var hotel := Hotel.of(self)
	return hotel != null and hotel.is_watched(to_global(at))


## Things that several props share, or a scrap that is thrown away.
func shared() -> Dictionary:
	var hotel := Hotel.of(self)
	return hotel.memory if hotel != null else {}


func pause(seconds: float) -> Signal:
	return get_tree().create_timer(seconds, false).timeout


## A material showing one cell of a picture in art/textures/hotel.
static func picture(file: String, cells := Vector2i.ONE, cell := Vector2i.ZERO, glow := 0.12) -> StandardMaterial3D:
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = load(PICTURES + file) as Texture2D
	paper.roughness = 0.6
	paper.uv1_scale = Vector3(1.0 / cells.x, 1.0 / cells.y, 1)
	paper.uv1_offset = Vector3(float(cell.x) / cells.x, float(cell.y) / cells.y, 0)
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	paper.emission_enabled = glow > 0.0
	paper.emission_texture = paper.albedo_texture
	paper.emission_energy_multiplier = glow
	return paper


## A flat picture facing +Z.
func sheet(size: Vector2, material: Material, at: Vector3, parent: Node3D = self) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = material
	return part(quad, at, parent)


## Something in a scene, such as a model, as a part.
func thing(path: String, at: Vector3, yaw := 0.0, size := 1.0, parent: Node3D = self) -> Node3D:
	var made := (load(path) as PackedScene).instantiate() as Node3D
	made.position = at
	made.rotation.y = deg_to_rad(yaw)
	made.scale = Vector3.ONE * size
	parent.add_child(made)
	Blocks.light_from_probes(made)
	return made


func _look() -> void:
	var hotel := Hotel.of(self)
	if hotel == null:
		return
	var place := hotel.player_place()
	var now := place == "room_" + number or (number == "2407" and place.begins_with("suite"))
	if now == inside:
		return
	inside = now
	if now:
		_entered(Time.get_ticks_msec() - _left_at > 20000)
	else:
		_left_at = Time.get_ticks_msec()
		_left()
