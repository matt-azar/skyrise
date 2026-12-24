class_name SecurityCamera
extends StaticBody3D
## A camera on a wall or ceiling. With a `feed` name, the security desk's
## computer shows what it sees and can turn it.

## What the security desk calls it. Empty for a camera nobody watches.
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

const LENS := Vector3(0, 0.17, 0.3)

var _turned := Vector2.ZERO


## Where the picture is taken from, in the building.
func lens() -> Transform3D:
	var facing := Basis(Vector3.UP, deg_to_rad(180.0 + pan + _turned.x)) * Basis(Vector3.RIGHT, deg_to_rad(-tilt + _turned.y))
	return global_transform.orthonormalized() * Transform3D(facing, LENS)


## Turns the lens by degrees to the right and down.
func look(degrees: Vector2) -> void:
	_turned.x = clampf(_turned.x - degrees.x, -reach, reach)
	_turned.y = clampf(_turned.y - degrees.y, -reach * 0.6, reach * 0.6)
