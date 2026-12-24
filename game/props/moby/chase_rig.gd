class_name MobyChaseRig
extends Node3D
## The whaleboat as the chase uses her: hull, five oars that pull by themselves, the
## steering oar, irons in the crotch, the line, and the small things she carries.
## The bow is toward -Z and the origin is on the waterline.

const LENGTH := 7.2
const SEATS: Array[Vector2] = [Vector2(-2.05, 1), Vector2(-1.15, -1), Vector2(-0.25, 1), Vector2(0.65, -1), Vector2(1.52, 1)] # z, and the blade's side
const STERN_EYE := Vector3(-0.14, 1.66, 2.90)
const BOW_EYE := Vector3(0.0, 1.62, -2.28)
const LOGGERHEAD := Vector3(0.34, 0.69, 2.36)
const CHOCKS := Vector3(0, 0.95, -3.55)
const TUB := Vector3(-0.02, 0.30, 1.08)
const PULL := 0.42 # How much of a stroke the blades are in the water
const LINE_COLOR := Color("a98458")

## Things to look at and use while drifting: where they are, from the boat's origin.
const THINGS: Dictionary[StringName, Vector3] = {
	&"compass": Vector3(-0.30, 0.47, 2.30),
	&"water": Vector3(0.33, 0.12, 1.80),
	&"keg": Vector3(-0.34, 0.12, 1.82),
	&"waif": Vector3(0.60, 0.34, -0.45),
}

var look: ShaderMaterial
var hull: MeshInstance3D
var broken: MeshInstance3D
var oars: Array[Node3D] = []
var steering: Node3D
var irons: Array[MeshInstance3D] = []
var piggin: MeshInstance3D
var lantern: Node3D
var bilge: MeshInstance3D
## The line inside the boat: from the tub to the loggerhead, and from there to the chocks.
var inboard: Array[MobyChaseRope] = []
## The line outside, from the chocks to whatever holds its end.
var outboard: MobyChaseRope
var needle: Node3D
var waif: Node3D
var waif_flag: ShaderMaterial
var lamp: OmniLight3D
var flame: MeshInstance3D

## How deep the water stands in her, from 0 to 1.
var water := 0.0:
	set(to):
		water = clampf(to, 0.0, 1.0)
		bilge.visible = water > 0.02
		bilge.position.y = lerpf(-0.13, 0.26, water)
		bilge.scale = Vector3(lerpf(0.55, 1.0, sqrt(water)), 1, lerpf(0.7, 1.0, sqrt(water)))
## Oars out of the water, raised, from 0 to 1.
var peaked := 0.0
## The starboard oars laid forward along her side, out of the way, from 0 to 1.
var laid := 0.0

var _clock := 0.0


func _init() -> void:
	name = "Rig"
	look = MobyChaseWorld.wood(0.12)
	hull = MobyChaseWorld.piece("Boat", self, look)
	broken = MobyChaseWorld.piece("Broken", self, look)
	broken.visible = false
	for seat: Vector2 in SEATS:
		var oar := Node3D.new()
		oar.position = _pin(seat)
		add_child(oar)
		MobyChaseWorld.piece("Oar", oar, look)
		oars.append(oar)
	steering = Node3D.new()
	steering.position = Vector3(-0.22, 0.93, 3.38)
	add_child(steering)
	MobyChaseWorld.piece("SteeringOar", steering, look)
	for i: int in 2:
		var iron := MobyChaseWorld.piece("Harpoon", self, look)
		irons.append(iron)
		stow(i)
	piggin = MobyChaseWorld.piece("Piggin", self, look, Vector3(-0.28, 0.255, 1.50))
	piggin.rotation_degrees = Vector3(0, 140, 0)
	_make_bilge()
	for i: int in 3:
		var rope := MobyChaseRope.new(0.0095, LINE_COLOR)
		add_child(rope)
		if i < 2:
			inboard.append(rope)
		else:
			outboard = rope
	inboard[0].lay(TUB + Vector3(0.12, 0.0, 0.1), LOGGERHEAD, 0.05)
	inboard[1].lay(LOGGERHEAD, CHOCKS, 0.16)
	outboard.visible = false
	needle = Node3D.new()
	needle.position = THINGS[&"compass"] + Vector3(0, 0.012, 0)
	add_child(needle)
	var card := CylinderMesh.new()
	card.top_radius = 0.058
	card.bottom_radius = 0.058
	card.height = 0.002
	_paint(card, Color("d9cfb2"), needle, Vector3.ZERO)
	var pointer := PrismMesh.new()
	pointer.size = Vector3(0.016, 0.052, 0.003)
	var north := _paint(pointer, Color("7a2018"), needle, Vector3(0, 0.003, -0.026))
	north.rotation_degrees.x = -90
	var tail := _paint(pointer, Color("20242a"), needle, Vector3(0, 0.003, 0.026))
	tail.rotation_degrees.x = 90
	waif = Node3D.new()
	waif.position = Vector3(0.60, 0.34, -0.45)
	add_child(waif)
	var pole := CylinderMesh.new()
	pole.top_radius = 0.013
	pole.bottom_radius = 0.016
	pole.height = 2.6
	pole.radial_segments = 8
	_paint(pole, Color("a28c66"), waif, Vector3.ZERO)
	waif_flag = MobyChaseWorld.wood()
	var flag := MobyChaseWorld.piece("Flag", waif, waif_flag, Vector3(0, 1.08, 0.01))
	flag.scale = Vector3(1, 0.42, 0.62)
	raise_waif(0.0)
	lantern = Node3D.new()
	lantern.position = Vector3(-0.27, 0.62, 3.22)
	add_child(lantern)
	MobyChaseWorld.piece("Lantern", lantern, look)
	var fire := SphereMesh.new()
	fire.radius = 0.014
	fire.height = 0.06
	flame = _paint(fire, Color("ffb45e"), lantern, Vector3(0, 0.125, 0))
	(flame.material_override as StandardMaterial3D).emission_enabled = true
	(flame.material_override as StandardMaterial3D).emission = Color("ffb45e")
	(flame.material_override as StandardMaterial3D).emission_energy_multiplier = 5.0
	lamp = OmniLight3D.new()
	lamp.position = Vector3(0, 0.35, 0)
	lamp.light_color = Color("ffb870")
	lamp.light_energy = 1.1
	lamp.omni_range = 5.0
	lamp.light_specular = 0.3
	lantern.add_child(lamp)
	light(false)
	water = 0.0
	stroke(0.7)


func light(lit: bool) -> void:
	lantern.visible = lit
	lamp.visible = lit


## 0 is lashed along her side, 1 is upright with the flag flying.
func raise_waif(up: float) -> void:
	waif.rotation = Vector3(lerpf(-PI / 2.0, 0.0, up), 0, 0)
	waif.position = Vector3(0.60, 0.34, -0.45).lerp(Vector3(0.52, 1.45, 1.95), up)
	(waif.get_child(1) as Node3D).visible = up > 0.3


## Puts an iron back in the crotch, or out of sight when it is gone.
func stow(i: int) -> void:
	irons[i].visible = true
	irons[i].transform = Transform3D(Basis.from_euler(Vector3(0.10, -0.10, 0)), Vector3(0.66, 0.95 + 0.16 * i, -2.75))


## Places the oars for a moment of the stroke, 0 to 1. The blades catch at 0.
## `reach` is how long the stroke is, from 0 to 1.
func stroke(at: float, reach := 1.0) -> void:
	var phase := fposmod(at, 1.0)
	for i: int in oars.size():
		var seat := SEATS[i]
		var own := fposmod(phase - 0.012 * (4 - i), 1.0) # A hair after the stroke oar
		var swing: float
		var dip: float
		if own < PULL:
			var t := own / PULL
			swing = lerpf(-0.62, 0.52, t * t * (3.0 - 2.0 * t))
			dip = -0.20 + 0.075 * pow(absf(t * 2.0 - 1.0), 6.0)
		else:
			var t := (own - PULL) / (1.0 - PULL)
			swing = lerpf(0.52, -0.62, t * t * (3.0 - 2.0 * t))
			dip = lerpf(-0.125, 0.055, sin(minf(t * 1.6, 1.0) * PI / 2.0)) if t < 0.84 else lerpf(0.055, -0.125, (t - 0.84) / 0.16)
		swing *= lerpf(0.35, 1.0, reach)
		swing = lerpf(swing, 0.10, peaked)
		dip = lerpf(dip, 0.52 + 0.03 * i, peaked)
		if seat.y > 0.0:
			swing = lerpf(swing, -1.36, laid)
			dip = lerpf(dip, 0.10 + 0.05 * i, laid)
		var way := Vector3(seat.y * cos(swing) * cos(dip), sin(dip), sin(swing) * cos(dip))
		oars[i].basis = _along(way)


## Turns the steering oar, from -1 (she turns to port) to 1.
func steer(by: float) -> void:
	steering.basis = _along(Vector3(-0.30 + by * 0.42, -0.24, 1.0).normalized())


## Where an oar's blade is, from the boat's origin.
func blade(i: int) -> Vector3:
	return oars[i].position + oars[i].basis.x * 3.0


## Shakes the running line. `speed` is in metres a second.
func run_line(delta: float, speed: float, tight: float) -> void:
	_clock += delta
	for rope: MobyChaseRope in inboard:
		rope.move(delta, speed, 0.012 * tight if speed > 0.5 else 0.002 * tight)
	outboard.move(delta, speed, 0.03 * tight)
	inboard[1].sag(0.16 * (1.0 - tight))


## Breaks her in two.
func break_up() -> void:
	hull.visible = false
	water = 0.0
	broken.visible = true
	for i: int in 3:
		oars[i].visible = false
	for rope: MobyChaseRope in inboard:
		rope.visible = false
	piggin.visible = false
	needle.visible = false
	waif.visible = false
	for iron: MeshInstance3D in irons:
		iron.visible = false


func _pin(seat: Vector2) -> Vector3:
	var z := seat.x - 0.30
	var a := absf(z / 3.6)
	return Vector3(seat.y * (0.94 * 1.05 * pow(1.0 - pow(a, 2.35), 0.72) + 0.0), 0.45 + 0.42 * pow(a, 2.2) + 0.10, z)


static func _along(way: Vector3) -> Basis:
	var x := way.normalized()
	var z := x.cross(Vector3.UP).normalized()
	return Basis(x, z.cross(x), z)


func _paint(mesh: Mesh, color: Color, parent: Node3D, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 0.8
	node.material_override = paint
	parent.add_child(node)
	return node


## The water inside her: a flat sheet with her outline.
func _make_bilge() -> void:
	var points := PackedVector3Array([Vector3.ZERO])
	var normals := PackedVector3Array([Vector3.UP])
	var triangles := PackedInt32Array()
	const N := 24
	for side: int in [1, -1]:
		for i: int in N:
			var t := lerpf(-0.93, 0.93, float(i) / (N - 1)) * side
			points.append(Vector3(side * 0.88 * pow(1.0 - pow(absf(t), 2.35), 0.72), 0, t * 3.6))
			normals.append(Vector3.UP)
	for i: int in N * 2:
		triangles.append_array([0, 1 + i, 1 + (i + 1) % (N * 2)])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = triangles
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	bilge = MeshInstance3D.new()
	bilge.name = "Bilge"
	bilge.mesh = mesh
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("16333a")
	paint.roughness = 0.08
	paint.metallic_specular = 0.7
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	bilge.material_override = paint
	bilge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bilge)
