class_name Office80Capsule
extends Held
## A brass and felt carrier for the pneumatic tubes. It holds one small thing,
## which stays exactly as it was.

const ID := &"office80_capsule"
const LENGTH := 0.25
const RADIUS := 0.043
const BRASS := "#b08a44 r0.35 m1"
const FELT := "#6a2f26 r0.98"
const CLEAR := "#cdd6c4 r0.08 a0.2"
## Longest and middle side of the largest thing that fits.
const ROOM := Vector2(0.3, 0.24)

var contents: Held
## The station that sent it.
var from := ""
## The people at the stations leave their own replies alone.
var is_reply := false

## Everything there is to see. Its Y axis is the capsule's length.
var look: Node3D
var _hold: Node3D
var _glimpse: Node3D

static var _shell: ArrayMesh


static func make(thing: Held = null, sender := "") -> Office80Capsule:
	var capsule := Office80Capsule.new()
	capsule.from = sender
	if thing != null:
		capsule.put_in(thing)
	return capsule


func _init() -> void:
	super(ID, "Tube capsule", Vector3(LENGTH, RADIUS * 2, RADIUS * 2))
	mass = 0.4
	pose = Transform3D(Basis.from_euler(Vector3(0.35, -0.35, 0.75)), Vector3(0.17, -0.24, -0.46))
	look = Node3D.new()
	look.position.y = RADIUS
	look.rotation.z = -PI / 2.0
	add_child(look)
	var body := MeshInstance3D.new()
	body.mesh = shell()
	body.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	look.add_child(body)
	_hold = Node3D.new()
	_hold.visible = false
	add_child(_hold)
	on_use = open


static func fits(thing: Held) -> bool:
	if thing == null or thing is Office80Capsule:
		return false
	if not OfficePaper.sheet_of(thing).is_empty():
		return true
	var sides: Array[float] = [thing.size.x, thing.size.y, thing.size.z]
	sides.sort()
	return sides[2] <= ROOM.x and sides[1] <= ROOM.y and sides[0] <= 0.14


func put_in(thing: Held) -> void:
	contents = thing
	if thing.get_parent() != null:
		thing.get_parent().remove_child(thing)
	_hold.add_child(thing)
	verb = "Open"
	_show_contents()


func take_out() -> Held:
	var thing := contents
	contents = null
	verb = ""
	if _glimpse != null:
		_glimpse.queue_free()
		_glimpse = null
	if thing != null:
		_hold.remove_child(thing)
	for page: Node in _hold.get_children():
		page.queue_free()
	return thing


## Opening it by hand leaves the empty capsule where the player looks.
func open(player: Player) -> void:
	if contents == null:
		Captions.say(player, "Empty. It smells of felt and pennies.")
		return
	Sounds.play(player, "office80_tube_open", Vector3.ZERO, -8.0)
	Hands.of(player).take(take_out())


func _show_contents() -> void:
	var sheet := OfficePaper.sheet_of(contents)
	_glimpse = Node3D.new()
	if not sheet.is_empty():
		var roll := MeshInstance3D.new()
		roll.mesh = _curl(minf(OfficePaper.size_of(sheet).y, 0.165))
		roll.material_override = Office80Sheets.page_material(_hold, sheet)
		roll.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		_glimpse.add_child(roll)
	else:
		# A likeness, so the thing itself is never bent out of shape.
		_copy_meshes(contents, _glimpse)
		var longest := contents.size[contents.size.max_axis_index()]
		var small := minf(1.0, minf(0.155 / longest, 0.06 / _middle(contents.size)))
		_glimpse.scale = Vector3.ONE * small
		if contents.size.max_axis_index() == 0:
			_glimpse.rotation.z = PI / 2.0
		elif contents.size.max_axis_index() == 2:
			_glimpse.rotation.x = PI / 2.0
		_glimpse.position = _glimpse.basis * (Vector3.DOWN * contents.size.y / 2.0)
	look.add_child(_glimpse)


## A picture of the capsule, for showing it on its way.
func likeness() -> Node3D:
	var ghost := Node3D.new()
	_copy_meshes(look, ghost)
	return ghost


## One with plain paper in it, for glimpses at speed.
static func passing() -> Node3D:
	var ghost := Node3D.new()
	for mesh: Mesh in [shell(), _curl(0.15)]:
		var body := MeshInstance3D.new()
		body.mesh = mesh
		body.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		ghost.add_child(body)
	(ghost.get_child(1) as MeshInstance3D).material_override = Blocks.material("#ece6d4 r0.9")
	return ghost


static func _copy_meshes(from: Node3D, to: Node3D) -> void:
	for child: Node in from.get_children():
		if not child is Node3D or not (child as Node3D).visible or child is CollisionObject3D:
			continue
		var copy: Node3D = MeshInstance3D.new() if child is MeshInstance3D else Node3D.new()
		if child is MeshInstance3D:
			(copy as MeshInstance3D).mesh = (child as MeshInstance3D).mesh
			(copy as MeshInstance3D).material_override = (child as MeshInstance3D).material_override
			(copy as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		copy.transform = (child as Node3D).transform
		to.add_child(copy)
		_copy_meshes(child as Node3D, copy)


static func _middle(size: Vector3) -> float:
	var sides: Array[float] = [size.x, size.y, size.z]
	sides.sort()
	return maxf(sides[1], 0.01)


## A sheet rolled a little more than once round.
static func _curl(tall: float) -> ArrayMesh:
	const STEPS := 30
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in STEPS:
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			var part := float(i + corner.x) / STEPS
			var angle := part * TAU * 1.2 - 2.4
			var out := Vector3(sin(angle), 0, cos(angle))
			tool.set_normal(out)
			tool.set_uv(Vector2(part, 1.0 - corner.y))
			tool.add_vertex(out * lerpf(0.026, 0.0325, part) + Vector3.UP * (corner.y - 0.5) * tall)
	return tool.commit()


## The empty capsule: one mesh that every copy shares.
static func shell() -> ArrayMesh:
	if _shell != null:
		return _shell
	var weld := Office80Weld.new()
	for flip: float in [0.0, 180.0]:
		var turn := Vector3(flip, 0, 0)
		var cap: Array[Vector2] = [Vector2(0, -0.125), Vector2(0.016, -0.125), Vector2(0.026, -0.1225), Vector2(0.032, -0.117),
				Vector2(0.034, -0.110), Vector2(0.034, -0.107), Vector2(0.0385, -0.106), Vector2(0.0385, -0.1035), Vector2(0.036, -0.103)]
		weld.lathe(cap, Vector3.ZERO, BRASS, turn, 32)
		var felt: Array[Vector2] = [Vector2(0.036, -0.103), Vector2(0.0415, -0.1015), Vector2(0.043, -0.097), Vector2(0.043, -0.092),
				Vector2(0.0415, -0.0875), Vector2(0.036, -0.086)]
		weld.lathe(felt, Vector3.ZERO, FELT, turn, 28)
		var collar: Array[Vector2] = [Vector2(0.036, -0.086), Vector2(0.0385, -0.0855), Vector2(0.0385, -0.080), Vector2(0.0372, -0.079),
				Vector2(0.0372, -0.073), Vector2(0.0355, -0.072), Vector2(0.034, -0.072)]
		weld.lathe(collar, Vector3.ZERO, BRASS, turn, 32)
		for i: int in 20: # Knurling, for twisting it open with cold hands.
			var angle := TAU * i / 20.0
			weld.box(Vector3(0.003, 0.008, 0.003), Vector3(sin(angle) * 0.0335, -0.1125 if flip == 0.0 else 0.1125, cos(angle) * 0.0335),
					BRASS, Vector3(0, rad_to_deg(angle), 0))
	# A domed bumper at one end, so there is a right way up.
	var bumper: Array[Vector2] = [Vector2(0.0, -0.131), Vector2(0.010, -0.1305), Vector2(0.015, -0.128), Vector2(0.016, -0.1245)]
	weld.lathe(bumper, Vector3.ZERO, FELT, Vector3.ZERO, 20)
	weld.lathe([Vector2(0.0355, -0.074), Vector2(0.0355, 0.074)] as Array[Vector2], Vector3.ZERO, CLEAR, Vector3.ZERO, 32)
	var stripes: Array[String] = ["#b5562a r0.6", "#c79a34 r0.6", "#2f6a66 r0.6"]
	for i: int in 3: # The company's three stripes.
		var low := 0.050 + i * 0.0065
		weld.lathe([Vector2(0.0357, low), Vector2(0.0361, low + 0.0004), Vector2(0.0361, low + 0.004), Vector2(0.0357, low + 0.0044)] as Array[Vector2],
				Vector3.ZERO, stripes[i], Vector3.ZERO, 32)
	_shell = weld.done()
	return _shell
