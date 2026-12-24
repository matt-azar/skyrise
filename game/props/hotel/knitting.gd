class_name HotelKnitting
extends HotelStory
## Mrs. Strand's knitting. It is a little longer on every visit, and has set
## off across the room.

const WIDE := 0.16
const STRIPE := 0.09
const COLORS: Array[String] = ["#8e2a2c r1", "#d8b868 r1", "#2f5a50 r1", "#d8b868 r1"]
const START := 7
const EACH_VISIT := 5
const MOST := 62

## Where it goes on the floor, from the basket: [x, z, x, z, ...].
@export var path: Array = [0.25, 0.1, 0.8, 0.5, 1.3, 0.35, 1.5, 0.95, 1.2, 1.6, 1.35, 2.4, 1.4, 3.6]

var _scarf: MeshInstance3D
var _needles: Node3D
var _curve := Curve3D.new()


func _ready() -> void:
	_curve.add_point(Vector3(0, 0.34, 0), Vector3.ZERO, Vector3(0.05, 0.06, 0.02))
	_curve.add_point(Vector3(0.2, 0.24, 0.06), Vector3(-0.03, 0.08, 0), Vector3(0.03, -0.1, 0.01))
	for i: int in range(0, path.size(), 2):
		var at := Vector3(path[i], 0.024, path[i + 1])
		var before := Vector3(path[maxi(i - 2, 0)], 0.024, path[maxi(i - 1, 1)])
		var after := Vector3(path[mini(i + 2, path.size() - 2)], 0.024, path[mini(i + 3, path.size() - 1)])
		var way := (after - before) * 0.2
		_curve.add_point(at, -way if i > 0 else Vector3(-0.04, 0.03, -0.01), way)
	_scarf = part(ArrayMesh.new(), Vector3.ZERO)
	_needles = pivot(Vector3(0, 0.36, 0))
	for side: float in [-1.0, 1.0]:
		var needle := pivot(Vector3.ZERO, _needles)
		needle.rotation = Vector3(0.5, side * 0.5, side * 1.05)
		cylinder(0.003, 0.3, Vector3(0, 0.06, 0), "#d8c8a0 r0.3", needle)
		ball(0.008, Vector3(0, 0.21, 0), "hotel_velvet_red", needle)
	handle("Knit a row", Vector3(0.36, 0.26, 0.34), Vector3(0, 0.36, 0), func(_by: Player) -> void: _knit())
	begin_story()
	_draw_scarf()


func rows() -> int:
	return mini(START + count("visits") * EACH_VISIT + count("mine"), MOST)


func _show_kept() -> void:
	_draw_scarf()


func _entered(visit: bool) -> void:
	if not visit:
		return
	if tally("visits") == 4:
		Captions.say(self, "It is longer than it was.", 3.0)
	_draw_scarf()


func _knit() -> void:
	tally("mine")
	for i: int in 3:
		sound("click", Vector3(0, 0.4, 0), -20.0, 2.0 + i * 0.1)
		var tween := create_tween()
		tween.tween_property(_needles, "rotation:y", 0.16, 0.1)
		tween.tween_property(_needles, "rotation:y", 0.0, 0.1)
		await pause(0.24)
	_draw_scarf()
	match count("mine"):
		1:
			Captions.say(self, "One row. Yours is a little tighter than hers.")
		10:
			Captions.say(self, "You have caught up with 1941.")


## Stripe after stripe along the path, ribbed so it looks knitted.
func _draw_scarf() -> void:
	const RIBS := 8
	var mesh := ArrayMesh.new()
	for color: int in 2:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(Blocks.material(COLORS[color * 2 if color == 0 else 1]))
		var any := false
		for stripe: int in rows():
			if (stripe % 2 == 0) != (color == 0):
				continue
			for step: int in 3:
				var a := _across((stripe + step / 3.0) * STRIPE)
				var b := _across((stripe + (step + 1) / 3.0) * STRIPE)
				if a.origin.distance_to(b.origin) < 0.001:
					continue
				any = true
				for rib: int in RIBS:
					var left := (float(rib) / RIBS - 0.5) * WIDE
					var right := (float(rib + 1) / RIBS - 0.5) * WIDE
					var up := 0.006 if rib % 2 == 0 else 0.0
					var down := 0.006 - up
					var normal := (a.basis.y + a.basis.x * (0.4 if rib % 2 == 0 else -0.4)).normalized()
					var corners: Array[Vector3] = [a * Vector3(left, up, 0), a * Vector3(right, down, 0), b * Vector3(right, down, 0), b * Vector3(left, up, 0)]
					for i: int in [0, 1, 2, 0, 2, 3, 2, 1, 0, 3, 2, 0]:
						tool.set_normal(normal)
						tool.add_vertex(corners[i])
		if any:
			tool.commit(mesh)
	_scarf.mesh = mesh


func _across(along: float) -> Transform3D:
	var far := minf(along, _curve.get_baked_length() - 0.02)
	var at := _curve.sample_baked(far)
	var way := (_curve.sample_baked(far + 0.02) - _curve.sample_baked(maxf(far - 0.02, 0.0))).normalized()
	var side := way.cross(Vector3.UP).normalized()
	return Transform3D(Basis(side, side.cross(way).normalized(), -way), at)
