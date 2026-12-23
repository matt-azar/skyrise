class_name Prop
extends StaticBody3D
## Base for props whose still parts come from data and whose moving and usable
## parts come from a script. See "script" in data/props.json.
##
## Parts made here are lit by the floor's light probes. Give the script
## `capture()` and `restore(state)` and call `remember()` to keep its state.

const SMALL := 0.25 # Metres.
const SMALL_REACH := 14.0


func remember() -> void:
	add_to_group(FloorManager.PERSIST)


## Something to look at and use. `action` gets the player.
func handle(prompt: String, size: Vector3, at: Vector3, action: Callable, parent: Node3D = self) -> Interactable:
	var made := Interactable.new()
	made.prompt = prompt
	made.position = at
	parent.add_child(made)
	Blocks.add_shape(made, "Shape", size, Vector3.ZERO)
	made.used.connect(action)
	return made


## A place to stop and do something here. The camera goes to `eye` and looks at
## `focus`, both from the prop's origin.
func station(prompt: String, hint: String, size: Vector3, at: Vector3, eye: Vector3, focus: Vector3) -> PropStation:
	var made := PropStation.new()
	made.name = "Station"
	made.prompt = prompt
	made.hint = hint
	made.position = at
	add_child(made)
	Blocks.add_shape(made, "Shape", size, Vector3.ZERO)
	made.view = Marker3D.new()
	made.add_child(made.view)
	var up := Vector3.UP if absf((focus - eye).normalized().y) < 0.98 else Vector3.FORWARD
	made.view.transform = Transform3D(Basis.looking_at(focus - eye, up), eye - at)
	return made


func box(size: Vector3, at: Vector3, material: String, parent: Node3D = self) -> MeshInstance3D:
	return part(Blocks.box_mesh(size, material), at, parent)


func rounded(size: Vector3, radius: float, at: Vector3, material: String, parent: Node3D = self) -> MeshInstance3D:
	return part(Blocks.rounded_mesh(size, radius, material), at, parent)


func cylinder(radius: float, height: float, at: Vector3, material: String, parent: Node3D = self) -> MeshInstance3D:
	return part(Blocks.cylinder_mesh(Vector3(radius * 2, height, radius * 2), material), at, parent)


func ball(radius: float, at: Vector3, material: String, parent: Node3D = self) -> MeshInstance3D:
	return part(Shapes.sphere(Vector3.ONE * radius * 2, Blocks.material(material)), at, parent)


func lathe(outline: Array[Vector2], at: Vector3, material: String, parent: Node3D = self) -> MeshInstance3D:
	return part(Shapes.lathe(PackedVector2Array(outline), Blocks.material(material)), at, parent)


func tube(path: Array[Vector3], radius: float, material: String, parent: Node3D = self) -> MeshInstance3D:
	return part(Shapes.tube(PackedVector3Array(path), radius, Blocks.material(material)), Vector3.ZERO, parent)


func part(mesh: Mesh, at: Vector3, parent: Node3D = self) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	if mesh != null and mesh.get_aabb().get_longest_axis_size() < SMALL: # Too small to see from afar.
		node.visibility_range_end = SMALL_REACH
	parent.add_child(node)
	return node


## An empty node to turn or slide parts around.
func pivot(at: Vector3, parent: Node3D = self) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	return node


func words(text: String, height: float, at: Vector3, color := Color.WHITE, font := "", parent: Node3D = self) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.pixel_size = height / 64.0
	label.outline_size = 0
	label.modulate = color
	label.position = at
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if not font.is_empty():
		label.font = Lettering.font(font)
	parent.add_child(label)
	return label


## A light that scripts can switch, unlike the baked ones in floor data.
func lamp(at: Vector3, color: Color, energy: float, reach: float, parent: Node3D = self) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.light_specular = 0.2
	light.light_bake_mode = Light3D.BAKE_DISABLED
	light.distance_fade_enabled = true
	light.distance_fade_begin = 22.0
	light.distance_fade_length = 6.0
	parent.add_child(light)
	return light


func sound(id: String, at := Vector3.ZERO, volume_db := 0.0, pitch := 1.0) -> void:
	Sounds.play(self, id, at, volume_db, pitch)


## A sound that repeats until stopped. It starts silent and stopped.
func loop(id: String, at := Vector3.ZERO, volume_db := 0.0, reach := 14.0, parent: Node3D = self) -> AudioStreamPlayer3D:
	Sounds.set_up()
	var speaker := AudioStreamPlayer3D.new()
	speaker.stream = Sounds.stream(id)
	speaker.bus = Sounds.ROOM_BUS
	speaker.volume_db = volume_db
	speaker.unit_size = 3.0
	speaker.max_distance = reach
	speaker.position = at
	parent.add_child(speaker)
	return speaker


func fact(id: String) -> void:
	Facts.announce(&"device_used", id)
