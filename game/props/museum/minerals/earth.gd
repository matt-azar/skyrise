extends Prop
## A globe that opens on a hinge to show what the Earth is made of.

const SIZE := 0.55
## Name, how far its middle is from the center (of 1), and what to say.
const LAYERS: Array[Array] = [
	["Inner core", 0.05, "Inner core. Solid iron, about as hot as the face of the Sun. It is squeezed too hard to melt."],
	["Outer core", 0.37, "Outer core. Liquid iron, always moving. It makes the magnetic field."],
	["Lower mantle", 0.72, "Lower mantle. Solid rock that flows about as fast as fingernails grow."],
	["Upper mantle", 0.945, "Upper mantle. Most lava begins here."],
	["Crust", 1.0, "Crust. At this size, about as thick as a coin. Everything anyone ever did is on it."],
]

var is_open := false

var _front: Node3D
var _door: Interactable
var _parts: Array[Interactable] = []
var _names: Node3D
var _tween: Tween


func _ready() -> void:
	remember()
	var middle := pivot(Vector3(0, 1.3, 0))
	middle.rotation.y = deg_to_rad(10)
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = load("res://art/textures/museum_blue_marble/color.jpg") as Texture2D
	skin.albedo_color = Color(1.35, 1.3, 1.2)
	skin.roughness = 0.45
	var face := MuseumCrystals.material("layers", {"radius": SIZE})
	part(_half(skin, -1.0), Vector3.ZERO, middle)
	part(_disc(face, 1.0), Vector3.ZERO, middle)
	_front = pivot(Vector3(-SIZE, 0, 0), middle)
	part(_half(skin, 1.0), Vector3(SIZE, 0, 0), _front)
	part(_disc(face, -1.0), Vector3(SIZE, 0, 0), _front)
	for up: float in [-0.12, 0.12]:
		cylinder(0.014, 0.1, Vector3(-SIZE - 0.008, up, 0), "museum_brass", middle)
	_names = pivot(Vector3.ZERO, middle)
	for i: int in LAYERS.size():
		var layer: Array = LAYERS[i]
		var x := float(layer[1]) * SIZE
		var y := -0.02 - 0.0 * i
		if i >= 3:
			y = 0.12 if i == 3 else -0.1
			x = sqrt(maxf(pow(float(layer[1]) * SIZE, 2.0) - y * y, 0.0))
		var made := handle(layer[0], Vector3(0.16 if i < 3 else 0.07, 0.3 if i < 3 else 0.16, 0.05), Vector3(x, y, 0.02), _tell.bind(i), middle)
		made.enabled = false
		_parts.append(made)
	_door = handle("Open the Earth", Vector3(1.0, 1.0, 0.5), Vector3(0, 0, 0.35), _swing, middle)
	lamp(Vector3(0.4, 2.35, 0.9), Color("fff4e4"), 1.3, 2.4)


func _swing(_player: Player) -> void:
	set_open(not is_open)


func set_open(open: bool, at_once := false) -> void:
	is_open = open
	for layer: Interactable in _parts:
		layer.enabled = open
	_door.prompt = "Close the Earth" if open else "Open the Earth"
	# While open, the handle is the half that swung away.
	_door.position = Vector3(-SIZE - 0.42, 0, 0.62) if open else Vector3(0, 0, 0.35)
	var goal := deg_to_rad(-128.0) if open else 0.0
	if _tween != null:
		_tween.kill()
	if at_once:
		_front.rotation.y = goal
		return
	sound("museum_hinge", Vector3(-0.5, 1.3, 0.1), -10.0, 1.0 if open else 1.12)
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_front, "rotation:y", goal, 1.5)
	if open:
		fact("museum/earth")


func _tell(_player: Player, which: int) -> void:
	sound("click", Vector3(0, 1.3, 0.1), -14.0)
	Captions.say(self, LAYERS[which][2])


func capture() -> Dictionary:
	return {"open": is_open}


func restore(state: Dictionary) -> void:
	set_open(bool(state.get("open", false)), true)


## Half of the outside, toward +Z or -Z.
func _half(look: Material, side: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(look)
	var rows := 24
	var columns := 24
	for row: int in rows:
		for column: int in columns:
			var ways: Array[Vector3] = []
			var spots: Array[Vector2] = []
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var down := PI * (row + step.y) / rows
				var share := float(column + step.x) / columns / 2.0 + (0.0 if side > 0.0 else 0.5)
				var angle := share * TAU # Runs from -x over +z to +x, and on round the back.
				ways.append(Vector3(-cos(angle) * sin(down), cos(down), sin(angle) * sin(down)))
				spots.append(Vector2(share + 0.04, float(row + step.y) / rows))
			for index: int in [0, 1, 2, 0, 2, 3]:
				tool.set_normal(ways[index])
				tool.set_uv(spots[index])
				tool.add_vertex(ways[index] * SIZE)
	return tool.commit()


func _disc(look: Material, side: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(look)
	for i: int in 64:
		var a := TAU * i / 64.0
		var b := TAU * (i + 1) / 64.0
		var rim: Array[Vector3] = [Vector3(cos(a), sin(a), 0) * SIZE, Vector3(cos(b), sin(b), 0) * SIZE]
		if side > 0.0:
			rim.reverse()
		for point: Vector3 in [Vector3.ZERO, rim[0], rim[1]]:
			tool.set_normal(Vector3(0, 0, side))
			tool.add_vertex(point)
	return tool.commit()
