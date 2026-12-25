class_name HospitalChildrenToy
extends Node3D
## One of the eight patients. Its origin is where it sits, and it faces +Z.
## `mended` shows it as it leaves the treatment table.

const DATA := "res://data/hospital/children.json"
const ORDER: Array[String] = ["bear", "soldier", "rabbit", "elephant", "duck", "giraffe", "owl", "dog"]
## Half as wide as each is, for a place on the bench, and how tall.
const SIZES: Dictionary[String, Vector2] = {
	"bear": Vector2(0.15, 0.35), "soldier": Vector2(0.08, 0.39), "rabbit": Vector2(0.125, 0.45), "elephant": Vector2(0.185, 0.33),
	"duck": Vector2(0.09, 0.32), "giraffe": Vector2(0.12, 0.52), "owl": Vector2(0.13, 0.34), "dog": Vector2(0.4, 0.17)}
const SEAM_FROM := 0.152
const SEAM_TO := 0.048

static var _data: Dictionary = {}

var id := ""
var mended := false
var parts: Dictionary[String, MeshInstance3D] = {}
var cast: HospitalChildrenCast
## Turns slowly while the duck's heart goes.
var heart: Node3D
var signature: Array = []

var _extras: Node3D


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(DATA).patients
	return _data


## {"name", "title", "complaint", "fits", "done", "visit"}.
static func about(toy: String) -> Dictionary:
	return data().get(toy, {})


static func make(toy: String, parent: Node3D, is_mended := false) -> HospitalChildrenToy:
	var made := HospitalChildrenToy.new()
	made.id = toy
	made.name = toy.capitalize()
	parent.add_child(made)
	made.parts = HospitalChildrenProp.model("draft_dog" if toy == "dog" else toy, made)
	made.show_as(is_mended)
	return made


func show_as(now_mended: bool) -> void:
	mended = now_mended
	if _extras != null:
		_extras.queue_free()
	_extras = Node3D.new()
	add_child(_extras)
	cast = null
	match id:
		"bear":
			if mended:
				put_button(0)
		"rabbit":
			_part("stuffing").visible = not mended
			if mended:
				for i: int in 9:
					stitch(i, 1.0)
		"giraffe":
			lean(0.0 if mended else 1.0)
			if mended:
				plaster().show_wrapped(1.0)
				cast.restore_strokes(signature)
		"duck":
			_part("window").transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.12), Vector3(0, 0.125, 0.111))
			_part("key").position = Vector3(0.074, 0.125, -0.03)
			if heart == null:
				_make_heart()
			beat(0.7 if mended else 0.0)
		"owl":
			drop_wing(0.0 if mended else 1.0)
			if mended:
				_bandage(Vector3(0.1, 0.17, 0.02), 0.05, Vector3(0, PI / 2.0, 0.25))
		"soldier":
			if mended: # A bandage round the hat, since he asked.
				_band(Vector3(0, 0.315, -0.003), 0.0372, 0.02)
		"elephant":
			if mended:
				_bandage(Vector3(0.0, 0.152, 0.2035), 0.026, Vector3(0.5, 0, 0.5))
		"dog":
			for i: int in 3:
				_part("coat_%d" % i).visible = mended and i == 2


## Sews one of the buttons of the tray over the bear's lost eye.
func put_button(which: int) -> MeshInstance3D:
	var head := _part("head")
	var old := head.get_node_or_null(^"Button")
	if old != null:
		old.free()
	if which < 0:
		return null
	var file := HospitalChildrenProp.model("buttons", head, ["button_%d" % which])
	var button := file["button_%d" % which]
	button.name = "Button"
	button.transform = Transform3D(Basis.looking_at(-Vector3(0.25, 0.12, 1).normalized()), Vector3(0.032, 0.275 - 0.19, 0.079))
	return button


## One stitch across the rabbit's seam. At `tight` 0 it is loose, at 1 it is pulled shut.
func stitch(i: int, tight: float) -> void:
	var y := lerpf(SEAM_FROM, SEAM_TO, i / 8.0)
	var wide := lerpf(0.017, 0.007, tight)
	var out := 0.0755 + 0.019 * sin(clampf((0.17 - y) / 0.14, 0.0, 1.0) * PI * 0.62)
	var points: Array[Vector3] = [Vector3(-wide, y + 0.003, out - 0.004), Vector3(-wide * 0.5, y + 0.001, out + 0.0035), Vector3(wide * 0.5, y - 0.001, out + 0.0035), Vector3(wide, y - 0.003, out - 0.004)]
	_mesh(Shapes.tube(PackedVector3Array(points), 0.0021, Blocks.material("#22459c r0.8"), 5))


## The giraffe's neck: 1 hangs to the side, 0 stands up.
func lean(amount: float) -> void:
	_part("neck").rotation = Vector3(0.16 * amount, 0.0, -0.95 * amount)


func plaster() -> HospitalChildrenCast:
	if cast == null:
		cast = HospitalChildrenCast.new()
		cast.length = 0.175
		cast.radius_from = 0.045
		cast.radius_to = 0.0405
		_extras.add_child(cast)
		cast.position = Vector3(0, 0.235, 0.002)
	return cast


## The duck's works. 0 has stopped.
func beat(speed: float) -> void:
	heart.set_meta(&"speed", speed)


## Turns whatever moves by itself. Whoever shows the toy calls it.
func tick(delta: float) -> void:
	if heart != null:
		var speed := float(heart.get_meta(&"speed", 0.0))
		heart.rotate_object_local(Vector3.UP, delta * speed * 3.0)
		_part("key").rotation.x -= delta * speed * 0.6


## The owl's right wing: 1 lies in front of him, 0 is where it belongs.
func drop_wing(amount: float) -> void:
	var wing := _part("wing_r")
	wing.transform = Transform3D(Basis.IDENTITY, Vector3(0.088, 0.185, 0)).interpolate_with(
			Transform3D(Basis.from_euler(Vector3(0, 0, PI / 2.0 + 0.1)), Vector3(0.05, 0.004, 0.17)), amount)


func _part(part: String) -> MeshInstance3D:
	return parts[part]


func _mesh(mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.visibility_range_end = 12.0
	_extras.add_child(node)
	return node


func _make_heart() -> void:
	heart = Node3D.new()
	heart.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.12), Vector3(0, 0.125, 0.1125))
	add_child(heart)
	var outline := PackedVector2Array()
	for i: int in 48: # A brass wheel with teeth.
		outline.append(Vector2.from_angle(TAU * i / 48.0) * (0.0195 if i % 4 < 2 else 0.0165))
	var wheel := MeshInstance3D.new()
	wheel.mesh = Shapes.prism(outline, 0.003, Blocks.material("#c99a3c r0.3 m0.85"))
	wheel.rotation.x = -PI / 2.0
	wheel.position.y = 0.003
	heart.add_child(wheel)
	var shape := PackedVector2Array()
	for i: int in 24:
		var t := TAU * i / 24.0
		shape.append(Vector2(16.0 * pow(sin(t), 3.0), 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) * 0.00062)
	var red := MeshInstance3D.new()
	red.mesh = Shapes.prism(shape, 0.003, Blocks.material("#b02a20 r0.25 g0.25"))
	red.rotation.x = -PI / 2.0
	red.position.y = 0.0055
	heart.add_child(red)
	for one: MeshInstance3D in [wheel, red]:
		one.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		one.visibility_range_end = 8.0


func _bandage(at: Vector3, long: float, turn: Vector3) -> void:
	var one := _mesh(Blocks.rounded_mesh(Vector3(long, long * 0.42, 0.003), 0.0014, "#f7f1e2 r0.95"))
	one.position = at
	one.rotation = turn
	for bar: Vector2 in [Vector2(0.07, 0.24), Vector2(0.24, 0.07)]:
		var cross := MeshInstance3D.new()
		cross.mesh = Blocks.box_mesh(Vector3(long * bar.x, long * bar.y, 0.004), "#22459c r0.8")
		cross.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		cross.visibility_range_end = 6.0
		one.add_child(cross)


func _band(at: Vector3, radius: float, tall: float) -> void:
	_mesh(Shapes.lathe(PackedVector2Array([Vector2(radius - 0.002, 0), Vector2(radius, 0), Vector2(radius + 0.0014, tall / 2.0), Vector2(radius, tall), Vector2(radius - 0.002, tall)]), Blocks.material("#f7f1e2 r0.95"))).position = at
	_bandage(at + Vector3(0, tall / 2.0, radius + 0.002), 0.03, Vector3.ZERO)
