class_name SecurityCamera
extends StaticBody3D
## A camera on a wall or ceiling. With a `feed` name, the lobby's security desk
## shows what it sees and can turn it. Those in data/cameras are hung by `Cctv`,
## and the security floor shows them all.

## What the lobby's security desk calls it. Empty for a camera it doesn't watch.
@export var feed := ""
## Its place in the grid.
@export var order := 0
## Degrees to the left of straight out from its mount, and down.
@export var pan := 0.0
@export var tilt := 20.0
@export var field := 56.0
## How far it can be turned from there, each way.
@export var reach := 38.0
## Where a chair may be seen, in metres ahead. 0 for never.
@export var stray := 0.0

const DOME_LENS := Vector3(0, -0.055, 0)
const SEEN_WITHIN := 16.0 # Metres. The domes are too small to see from farther.

static var _dome_meshes: Dictionary[String, Mesh] = {}

## Where the glass is, from the mount.
var lens_at := Vector3(0, 0.17, 0.3)

var _turned := Vector2.ZERO


## A dome the size of a teacup, on a ceiling or on a short arm from a wall.
static func make_dome(finish: String, arm: bool) -> SecurityCamera:
	var made := SecurityCamera.new()
	made.lens_at = DOME_LENS + (Vector3(0, 0, 0.16) if arm else Vector3.ZERO)
	if _dome_meshes.is_empty():
		_dome_meshes["glass"] = Shapes.lathe(PackedVector2Array([Vector2(0.0, -0.066), Vector2(0.02, -0.063),
				Vector2(0.036, -0.052), Vector2(0.044, -0.036), Vector2(0.046, -0.02)]), Blocks.material("#0b0d10 r0.12 m0.2"), 16)
	if not _dome_meshes.has(finish):
		_dome_meshes[finish] = Shapes.lathe(PackedVector2Array([Vector2(0.044, -0.021), Vector2(0.056, -0.021),
				Vector2(0.062, -0.012), Vector2(0.062, 0.0)]), Blocks.material(finish), 16)
	var middle := made.lens_at - DOME_LENS
	for id: String in ["glass", finish]:
		made._add_part(_dome_meshes[id], middle)
	if arm:
		if not _dome_meshes.has(finish + " arm"):
			_dome_meshes[finish + " arm"] = Blocks.box_mesh(Vector3(0.05, 0.02, 0.2), finish)
		made._add_part(_dome_meshes[finish + " arm"], Vector3(0, 0.01, 0.1))
	return made


func _add_part(mesh: Mesh, at: Vector3) -> void:
	var part := Blocks.add_mesh(self, "Part%d" % (get_child_count() + 1), mesh, at)
	part.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.visibility_range_end = SEEN_WITHIN


## Points the lens at a place given from the same origin as the camera's own.
func aim_at(target: Vector3) -> void:
	var away := Basis(Vector3.UP, -rotation.y) * (target - transform * lens_at)
	pan = rad_to_deg(atan2(away.x, away.z))
	tilt = rad_to_deg(atan2(-away.y, Vector2(away.x, away.z).length()))


## Where the picture is taken from, in the building.
func lens() -> Transform3D:
	var facing := Basis(Vector3.UP, deg_to_rad(180.0 + pan + _turned.x)) * Basis(Vector3.RIGHT, deg_to_rad(-tilt + _turned.y))
	return global_transform.orthonormalized() * Transform3D(facing, lens_at)


## Turns the lens by degrees to the right and down.
func look(degrees: Vector2) -> void:
	_turned.x = clampf(_turned.x - degrees.x, -reach, reach)
	_turned.y = clampf(_turned.y - degrees.y, -reach * 0.6, reach * 0.6)
