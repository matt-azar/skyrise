class_name DinerCarTop
extends MeshInstance3D
## The canvas top of the convertible: five bows that swing up from behind the back seat
## to the windshield, with cloth between them. It is drawn again only while it moves.

const SECONDS := 4.0
const AXLE := Vector2(-1.06, 0.95) # z and y of the hinge.
## Each bow when up: z in the middle, z at the sides, y in the middle, y at the sides,
## half its width, and the y where its cloth ends below the side.
const UP: Array[Array] = [
	[0.735, 0.545, 1.292, 1.250, 0.755, 1.235],
	[0.36, 0.33, 1.465, 1.300, 0.735, 1.275],
	[-0.25, -0.27, 1.545, 1.335, 0.715, 1.310],
	[-0.85, -0.86, 1.520, 1.300, 0.715, 1.000],
	[-1.24, -1.20, 1.365, 1.200, 0.730, 1.000],
	[-1.53, -1.40, 0.975, 0.985, 0.760, 0.975],
]
## And folded behind the seat, one on the other.
const DOWN: Array[Array] = [
	[-1.20, -1.22, 1.085, 1.020, 0.640, 0.985],
	[-1.50, -1.46, 1.070, 1.010, 0.650, 0.980],
	[-1.17, -1.20, 1.050, 1.000, 0.655, 0.975],
	[-1.52, -1.48, 1.020, 0.990, 0.660, 0.970],
	[-1.19, -1.22, 1.000, 0.980, 0.665, 0.965],
	[-1.53, -1.48, 0.970, 0.975, 0.670, 0.960],
]
const ACROSS := 14

var raised := false

var _now := 0.0 # 0 folded, 1 up.
var _cloth: StandardMaterial3D
var _pane: StandardMaterial3D


func setup(color: String) -> void:
	_cloth = StandardMaterial3D.new()
	_cloth.albedo_color = Color(color).darkened(0.06)
	_cloth.roughness = 0.92
	_cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	_pane = StandardMaterial3D.new()
	_pane.albedo_color = Color(0.55, 0.62, 0.62, 0.28)
	_pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_pane.cull_mode = BaseMaterial3D.CULL_DISABLED
	_pane.roughness = 0.08
	gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	set_process(false)
	_draw_it()


func is_moving() -> bool:
	return is_processing()


func move(up: bool) -> void:
	raised = up
	set_process(true)


func set_raised(up: bool) -> void:
	raised = up
	_now = 1.0 if up else 0.0
	set_process(false)
	_draw_it()


func _process(delta: float) -> void:
	_now = move_toward(_now, 1.0 if raised else 0.0, delta / SECONDS)
	_draw_it()
	if is_equal_approx(_now, 1.0 if raised else 0.0):
		set_process(false)


## A point that swings round the hinge from one place to the other, over the top.
func _swing(from: Vector2, to: Vector2, t: float) -> Vector2:
	var a := from - AXLE
	var b := to - AXLE
	var first := atan2(a.y, -a.x) # Counted from straight back.
	var last := atan2(b.y, -b.x)
	var angle := lerpf(first, last, t)
	var reach := lerpf(a.length(), b.length(), smoothstep(0.0, 1.0, t))
	return AXLE + Vector2(-cos(angle), sin(angle)) * reach


func _draw_it() -> void:
	var t := smoothstep(0.0, 1.0, _now)
	var rows: Array[PackedVector3Array] = []
	for i: int in UP.size():
		var up := UP[i]
		var down := DOWN[i]
		var late := clampf(t * 1.25 - 0.05 * i, 0.0, 1.0) # The front bow leads.
		var middle := _swing(Vector2(down[0], down[2]), Vector2(up[0], up[2]), late)
		var side := _swing(Vector2(down[1], down[3]), Vector2(up[1], up[3]), late)
		var wide := lerpf(down[4], up[4], late)
		var drop := lerpf(float(down[3]) - float(down[5]), float(up[3]) - float(up[5]), late)
		var row := PackedVector3Array()
		row.append(Vector3(-wide - 0.012, side.y - drop, side.x))
		for k: int in ACROSS + 1:
			var u := sin((float(k) / ACROSS - 0.5) * PI)
			var bend := pow(absf(u), 2.6)
			row.append(Vector3(wide * u, lerpf(middle.y, side.y, bend), lerpf(middle.x, side.x, u * u)))
		row.append(Vector3(wide + 0.012, side.y - drop, side.x))
		rows.append(row)
	var made := ArrayMesh.new()
	for clear: bool in [false, true]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i: int in rows.size() - 1:
			for k: int in rows[i].size() - 1:
				var window := i == 4 and k >= 4 and k <= rows[i].size() - 6
				if window != clear:
					continue
				for spot: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					tool.set_smooth_group(k + 40 if k == 0 or k == rows[i].size() - 2 else i)
					tool.add_vertex(rows[i + spot.x][k + spot.y])
		tool.generate_normals()
		tool.set_material(_pane if clear else _cloth)
		tool.commit(made)
	mesh = made
