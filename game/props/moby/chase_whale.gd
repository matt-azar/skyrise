class_name MobyChaseWhale
extends Node3D
## The white whale, 24 m long. His head is toward -Z and the middle of his body is
## the origin: his forehead is at z -10, the notch of his flukes at +13, his hump's
## top at (0, 4.1, 4.9) and his eyes at (±1.57, -1, -3.3).
##
##   var whale := MobyChaseWhale.make()
##   add_child(whale)
##   whale.swim(delta, 0.5)      # Each frame, or set the values below by hand
##
## tools/moby/chase_whale.py sculpts him, and chase_whale.gdshader bends him. He is
## one mesh and one material, so he costs one draw.

const MODEL := "res://art/models/moby_chase/whale.glb"
const SKIN := "res://art/models/moby_chase/whale_skin.webp"
const LENGTH := 24.0
const BLOWHOLE := Vector3(-0.62, 2.0, -9.05)
const HUMP := Vector3(0, 4.1, 4.9)
const EYE := Vector3(1.57, -1.01, -3.29) ## His right one. The other has -x.
const POLE := Vector3(-0.23, 5.1, 3.35) ## Top of the shattered lance in his back
const NECK := -2.6 # As in the shader

static var _mesh: Mesh

## Where his flukes are in their stroke, in radians.
var beat := 0.0:
	set(to):
		beat = to
		_tell(&"beat", to)
## How far they move each way, in metres. 0.3 is drifting, 1.4 is flight.
var beat_size := 0.5:
	set(to):
		beat_size = to
		_tell(&"beat_size", to)
## Radians that each metre of him bends. 0.05 is a high arch, with head and flukes down.
var arch := 0.0:
	set(to):
		arch = to
		_tell(&"arch", to)
## The same sideways, with head and flukes toward his right.
var bend := 0.0:
	set(to):
		bend = to
		_tell(&"bend", to)
## How far his jaw hangs open, in radians. 1.2 is all it will go.
var jaw := 0.04:
	set(to):
		jaw = to
		_tell(&"jaw", to)

var body: MeshInstance3D
var skin: ShaderMaterial


static func make() -> MobyChaseWhale:
	return MobyChaseWhale.new()


## His shape alone, without his material.
static func mesh() -> Mesh:
	if _mesh == null:
		var scene := (load(MODEL) as PackedScene).instantiate()
		_mesh = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		scene.free()
	return _mesh


## A new material, so that each whale can be posed apart.
static func material() -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load("res://game/props/moby/chase_whale.gdshader")
	made.set_shader_parameter(&"skin", load(SKIN))
	return made


func _init() -> void:
	name = "Whale"
	skin = material()
	body = MeshInstance3D.new()
	body.name = "Body"
	body.mesh = mesh()
	body.material_override = skin
	body.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	body.extra_cull_margin = 4.0 # He bends out of the box he was made in.
	add_child(body)
	for id: StringName in [&"beat", &"beat_size", &"arch", &"bend", &"jaw"]:
		_tell(id, get(id))


## Moves his flukes on. `speed` is in strokes a second.
func swim(delta: float, speed: float) -> void:
	beat = wrapf(beat + delta * speed * TAU, 0.0, TAU * 2.0)


## Where a point of his body is now, bent as he is, in his parent's space.
func point(local: Vector3) -> Vector3:
	var p := local
	var d := maxf(p.z - NECK, 0.0) / 16.6
	p.y += beat_size * d * d * sin(beat - d * 1.9)
	var q := _curl(Vector2(p.y, p.z), arch)
	p.y = q.x
	p.z = q.y
	q = _curl(Vector2(p.x, p.z), bend)
	p.x = q.x
	p.z = q.y
	return transform * p


static func _curl(q: Vector2, k: float) -> Vector2:
	if absf(k) < 0.0001:
		return q
	var r := 1.0 / k
	return Vector2((q.x + r) * cos(k * q.y) - r, (q.x + r) * sin(k * q.y))


func _tell(id: StringName, value: float) -> void:
	if skin != null:
		skin.set_shader_parameter(id, value)
