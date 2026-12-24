class_name MobyChapelPainting
extends Prop
## The large painting behind the pulpit. The origin is its middle, on the wall.
##
## There is something white in the sea. It is never seen to move, but it is not
## always where it was, and some days it is not there.

const PICTURE := "res://art/pictures/moby_chapel/storm.jpg"
const WHITE := "res://art/pictures/moby_chapel/white.png"
const SIZE := Vector2(4.4, 2.98)
## Where it can be: across and up from the middle, as shares of the picture, and how large.
const PLACES: Array[Vector3] = [
	Vector3(2, 2, 0), # Nowhere
	Vector3(0.235, -0.190, 0.10), Vector3(0.115, -0.176, 0.12), Vector3(0.330, -0.290, 0.17), Vector3(-0.115, -0.345, 0.20), Vector3(0.200, -0.385, 0.26),
]
const REST := 25.0 # Seconds it stays at least.

var place := 0

var _white: MeshInstance3D
var _since := 0.0
var _was_seen := false


func _ready() -> void:
	remember()
	var canvas := QuadMesh.new()
	canvas.size = SIZE
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(PICTURE) as Texture2D
	paint.roughness = 0.62
	paint.emission_enabled = true # So that it is not lost over the lamps.
	paint.emission_texture = paint.albedo_texture
	paint.emission_energy_multiplier = 0.10
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	canvas.material = paint
	part(canvas, Vector3(0, 0, 0.03))
	var back := QuadMesh.new()
	back.size = Vector2(1.0, 0.375)
	var ghost := StandardMaterial3D.new()
	ghost.albedo_texture = load(WHITE) as Texture2D
	ghost.albedo_color = Color(0.74, 0.76, 0.72, 0.78)
	ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost.roughness = 0.62
	back.material = ghost
	_white = part(back, Vector3(0, 0, 0.0325))
	_white.visibility_range_end = 0.0
	var clock := Timer.new()
	clock.wait_time = 1.0
	clock.timeout.connect(_look)
	add_child(clock)
	clock.start()
	_show()


func _look() -> void:
	var pequod := Pequod.of(self)
	if pequod == null:
		return
	_since += 1.0
	var points: Array[Vector3] = [global_position + global_basis.z * 0.2]
	for corner: Vector2 in [Vector2(-0.45, -0.4), Vector2(0.45, -0.4), Vector2(0.1, -0.35), Vector2(0.0, 0.4)]:
		points.append(to_global(Vector3(corner.x * SIZE.x, corner.y * SIZE.y, 0.2)))
	var seen := pequod.is_any_watched(points)
	if not seen and _was_seen and _since > REST:
		_was_seen = false
		_since = 0.0
		move_on()
	elif seen:
		_was_seen = true


## It comes nearer, a place at a time, and then is gone for a while.
func move_on() -> void:
	place = (place + 1) % PLACES.size()
	_show()


func _show() -> void:
	var at := PLACES[place]
	_white.visible = at.z > 0.0
	_white.position = Vector3(at.x * SIZE.x, at.y * SIZE.y, 0.0325)
	_white.scale = Vector3(at.z * SIZE.x * 0.62, at.z * SIZE.x * 0.62, 1)


func capture() -> Variant:
	return place


func restore(state: Variant) -> void:
	place = posmod(int(state), PLACES.size())
	_show()
