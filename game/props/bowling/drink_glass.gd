class_name BarGlass
extends Node3D
## A bar glass and what is in it. Amounts are in fluid ounces.
##
## Whatever is poured lies in bands, newest on top, until it is stirred.

const OUNCE := 2.957e-5 # In cubic meters.
const MOST_BANDS := 8
const CUBE := 0.021
const CUBE_OUNCES := 0.42
const LIQUID := preload("res://game/props/bowling/drink_liquid.gdshader")
const CLEAR := preload("res://game/props/bowling/drink_glass.gdshader")

## The outline of the glass, then of the space inside it, as [radius, height].
const SHAPES: Dictionary[String, Array] = {
	"coupe": [
		[[0, 0], [0.034, 0], [0.035, 0.002], [0.02, 0.0045], [0.006, 0.009], [0.0038, 0.02], [0.0036, 0.075], [0.006, 0.084],
				[0.022, 0.091], [0.037, 0.101], [0.0455, 0.115], [0.048, 0.132], [0.0472, 0.1325], [0.0445, 0.116], [0.036, 0.1025], [0.021, 0.0925], [0, 0.088]],
		[[0, 0.088], [0.021, 0.0926], [0.0358, 0.1027], [0.0443, 0.1161], [0.0468, 0.131]]],
	"rocks": [
		[[0, 0], [0.034, 0], [0.036, 0.002], [0.0385, 0.088], [0.037, 0.0885], [0.0345, 0.013], [0, 0.0115]],
		[[0, 0.012], [0.0343, 0.0135], [0.0367, 0.087]]],
	"highball": [
		[[0, 0], [0.029, 0], [0.031, 0.002], [0.0325, 0.148], [0.0312, 0.1485], [0.0296, 0.012], [0, 0.0105]],
		[[0, 0.011], [0.0294, 0.0125], [0.0309, 0.147]]],
	"pint": [
		[[0, 0], [0.03, 0], [0.032, 0.002], [0.0345, 0.09], [0.0425, 0.112], [0.043, 0.152], [0.0417, 0.1525], [0.041, 0.1135], [0.033, 0.0905], [0.0305, 0.01], [0, 0.0085]],
		[[0, 0.009], [0.0303, 0.0105], [0.0328, 0.0905], [0.0408, 0.1135], [0.0414, 0.151]]],
	"flute": [
		[[0, 0], [0.03, 0], [0.031, 0.002], [0.015, 0.005], [0.0045, 0.012], [0.0038, 0.07], [0.008, 0.08], [0.0195, 0.1], [0.0265, 0.14], [0.0275, 0.215],
				[0.0267, 0.2155], [0.0256, 0.14], [0.0185, 0.1015], [0, 0.0855]],
		[[0, 0.0855], [0.0183, 0.102], [0.0254, 0.1405], [0.0265, 0.214]]],
	"fountain": [
		[[0, 0], [0.04, 0], [0.041, 0.003], [0.016, 0.008], [0.009, 0.016], [0.012, 0.024], [0.026, 0.034], [0.031, 0.06], [0.0395, 0.168], [0.045, 0.176],
				[0.0442, 0.177], [0.038, 0.169], [0.0295, 0.061], [0.0245, 0.036], [0, 0.031]],
		[[0, 0.0315], [0.0243, 0.0365], [0.0293, 0.061], [0.0378, 0.168]]],
	"dish": [
		[[0, 0], [0.036, 0], [0.037, 0.003], [0.012, 0.008], [0.007, 0.016], [0.007, 0.03], [0.016, 0.036], [0.038, 0.046], [0.05, 0.066], [0.057, 0.09],
				[0.0562, 0.091], [0.0488, 0.067], [0.0368, 0.048], [0, 0.04]],
		[[0, 0.0405], [0.0366, 0.0485], [0.0486, 0.0675], [0.0555, 0.0895]]],
	"mixing": [
		[[0, 0], [0.034, 0], [0.036, 0.003], [0.0455, 0.148], [0.0437, 0.1485], [0.034, 0.014], [0, 0.012]],
		[[0, 0.0125], [0.0338, 0.0145], [0.0434, 0.147]]],
}

static var _meshes: Dictionary[String, Mesh] = {}
static var _paints: Dictionary[String, ShaderMaterial] = {}

var kind := "rocks"
var bands: Array[Dictionary] = []
var ice := 0
var cherries := 0
var lemons := 0
## Anything else on it, in order: "twist", "lime", "orange", "mint", "scoop_vanilla", "whip".
var extras: Array[String] = []
## Height of the froth on top, in meters.
var foam := 0.0
var fizz := 0.0

var _up := Vector3.UP
var _body: MeshInstance3D
var _top: MeshInstance3D
var _paint: ShaderMaterial
var _top_paint: ShaderMaterial
var _cubes: Array[MeshInstance3D] = []
var _garnish: Node3D


static func make(new_kind: String) -> BarGlass:
	var glass := BarGlass.new()
	glass.kind = new_kind
	glass._build()
	return glass


static func clear_glass(tint := Color(0.86, 0.95, 0.95), body := 0.035, order := 0) -> ShaderMaterial:
	var key := "%s %s %d" % [tint.to_html(), body, order]
	if not _paints.has(key):
		var paint := ShaderMaterial.new()
		paint.shader = CLEAR
		paint.set_shader_parameter(&"tint", tint)
		paint.set_shader_parameter(&"body", body)
		paint.render_priority = order
		_paints[key] = paint
	return _paints[key]


static func outline(shape_kind: String, inside: bool) -> PackedVector2Array:
	var points := PackedVector2Array()
	for point: Array in SHAPES[shape_kind][1 if inside else 0]:
		points.append(Vector2(point[0], point[1]))
	return points


static func height_of(shape_kind: String) -> float:
	var tallest := 0.0
	for point: Vector2 in outline(shape_kind, false):
		tallest = maxf(tallest, point.y)
	return tallest


## How much it holds.
static func room_in(shape_kind: String) -> float:
	var sum := 0.0
	var points := outline(shape_kind, true)
	for i: int in points.size() - 1:
		sum += _slice(points[i], points[i + 1])
	return sum


func total() -> float:
	var sum := 0.0
	for band: Dictionary in bands:
		sum += float(band.oz)
	return sum


## Room left before it runs over.
func room_left() -> float:
	return room_in(kind) - total() - ice * CUBE_OUNCES


func pour(tint: Color, stops: float, ounces: float) -> void:
	if ounces <= 0.0:
		return
	var last: Dictionary = bands.back() if not bands.is_empty() else {}
	if not last.is_empty() and (last.tint as Color).is_equal_approx(tint):
		last.oz = float(last.oz) + ounces
	else:
		bands.append({"tint": tint, "stops": stops, "oz": ounces})
	if bands.size() > MOST_BANDS:
		var low: Array[Dictionary] = [bands.pop_front(), bands.pop_front()]
		bands.push_front(_blend(low))
	refresh()


## Turns the bands into one color.
func stir() -> void:
	if bands.size() > 1:
		bands = [_blend(bands)]
	refresh()


func blended() -> Dictionary:
	return _blend(bands)


## Drinks from the top. Returns how much came out.
func sip(ounces: float) -> float:
	var wanted := ounces
	while wanted > 0.0 and not bands.is_empty():
		var top: Dictionary = bands.back()
		var gone := minf(wanted, float(top.oz))
		top.oz = float(top.oz) - gone
		wanted -= gone
		if float(top.oz) < 0.005:
			bands.pop_back()
	foam = maxf(foam - ounces * 0.001, 0.0)
	refresh()
	return ounces - wanted


func empty() -> void:
	bands.clear()
	ice = 0
	cherries = 0
	lemons = 0
	extras.clear()
	foam = 0.0
	fizz = 0.0
	_dress()
	refresh()


func add_ice(count := 1) -> void:
	ice += count
	_dress()
	refresh()


func add_garnish(what: String) -> void:
	if what == "cherry":
		cherries += 1
	elif what == "lemon":
		lemons += 1
	else:
		extras.append(what)
	_dress()


## The height of the surface above the foot of the glass.
func surface() -> float:
	return _height_for(total() + (ice * CUBE_OUNCES if not bands.is_empty() else 0.0))


func capture() -> Dictionary:
	var kept: Array = []
	for band: Dictionary in bands:
		kept.append([(band.tint as Color).to_html(false), band.stops, band.oz])
	return {"kind": kind, "bands": kept, "ice": ice, "cherries": cherries, "lemons": lemons, "extras": extras.duplicate(), "foam": foam, "fizz": fizz}


static func from_state(state: Dictionary) -> BarGlass:
	var glass := make(String(state.get("kind", "rocks")))
	for band: Array in state.get("bands", []):
		glass.bands.append({"tint": Color(String(band[0])), "stops": float(band[1]), "oz": float(band[2])})
	glass.ice = int(state.get("ice", 0))
	glass.cherries = int(state.get("cherries", 0))
	glass.lemons = int(state.get("lemons", 0))
	for one: String in state.get("extras", []):
		glass.extras.append(one)
	glass.foam = float(state.get("foam", 0.0))
	glass.fizz = float(state.get("fizz", 0.0))
	glass._dress()
	glass.refresh()
	return glass


## Keeps the drink level while the glass tips. Call it after turning the glass.
func level_off() -> void:
	_up = (global_basis.orthonormalized().inverse() * Vector3.UP).normalized()
	refresh()


## Fits the liquid to what is in the glass.
func refresh() -> void:
	var level := surface()
	_body.visible = not bands.is_empty()
	_top.visible = _body.visible
	if _body.visible:
		var colors := PackedColorArray()
		var tops := PackedFloat32Array()
		var sum := 0.0
		var share := (total() + ice * CUBE_OUNCES) / maxf(total(), 0.001)
		for band: Dictionary in bands:
			sum += float(band.oz) * share
			colors.append(Color(band.tint as Color, float(band.stops)))
			tops.append(_height_for(sum))
		while colors.size() < MOST_BANDS:
			colors.append(colors[-1])
			tops.append(1.0)
		for paint: ShaderMaterial in [_paint, _top_paint]:
			paint.set_shader_parameter(&"bands", colors)
			paint.set_shader_parameter(&"tops", tops)
			paint.set_shader_parameter(&"count", bands.size())
			paint.set_shader_parameter(&"level", level)
			paint.set_shader_parameter(&"foam", foam)
			paint.set_shader_parameter(&"fizz", fizz)
		var across := _radius_at(level + foam)
		# A tall drink can lean further than a shallow one before it meets the bottom or the rim.
		var side := Vector3(_up.x, 0, _up.z)
		var room := minf(level - outline(kind, true)[1].y, height_of(kind) - level - foam) + 0.004
		var slant := minf(side.length() / maxf(_up.y, 0.2), clampf(room / across, 0.0, 1.2))
		side = side.normalized()
		var up := (Vector3.UP + side * slant).normalized() if slant > 0.001 else Vector3.UP
		_paint.set_shader_parameter(&"up", up)
		var turn := Basis(Vector3.UP.cross(side), atan(slant)) if slant > 0.001 else Basis.IDENTITY
		var long := Basis.IDENTITY if slant <= 0.001 else Basis(Vector3.UP, atan2(side.x, side.z)) * Basis.from_scale(Vector3(1, 1, sqrt(1.0 + slant * slant))) * Basis(Vector3.UP, -atan2(side.x, side.z))
		_top.transform = Transform3D(turn * long * Basis.from_scale(Vector3(across, 1, across)), Vector3(0, level + foam, 0))
	var stack := _cube_spot(maxi(_cubes.size() - 1, 0)).y + CUBE
	var lift := maxf(level - stack + CUBE * 0.45, 0.0) if _body.visible else 0.0
	for i: int in _cubes.size():
		_cubes[i].position = _cube_spot(i) + Vector3.UP * lift


func _build() -> void:
	if not _meshes.has(kind):
		_meshes[kind] = Shapes.lathe(outline(kind, false), clear_glass(), 32)
		_meshes[kind + " inside"] = Shapes.lathe(outline(kind, true), null, 28)
	if not _meshes.has("disc"):
		_meshes["disc"] = Shapes.lathe(PackedVector2Array([Vector2(1, 0), Vector2(0.5, 0), Vector2(0, 0)]), null, 28)
	_paint = ShaderMaterial.new()
	_paint.shader = LIQUID
	_paint.render_priority = -1
	_top_paint = _paint.duplicate() as ShaderMaterial
	_top_paint.set_shader_parameter(&"surface", true)
	_body = _add(_meshes[kind + " inside"], _paint)
	_top = _add(_meshes["disc"], _top_paint)
	_add(_meshes[kind], clear_glass())
	_garnish = Node3D.new()
	add_child(_garnish)
	refresh()


func _add(mesh: Mesh, paint: Material, parent: Node3D = self) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


## Ice cubes, and the garnish on the rim.
func _dress() -> void:
	while _cubes.size() > ice:
		(_cubes.pop_back() as Node).queue_free()
	while _cubes.size() < ice:
		if not _meshes.has("cube"):
			_meshes["cube"] = Blocks.rounded_mesh(Vector3.ONE * CUBE, 0.004, "glass")
		var cube := _add(_meshes["cube"], clear_glass(Color(0.9, 0.96, 1.0), 0.3, -2))
		cube.rotation = Vector3(_cubes.size() * 1.3, _cubes.size() * 2.1, _cubes.size() * 0.7) * 0.5
		_cubes.append(cube)
	for old: Node in _garnish.get_children():
		old.queue_free()
	var rim := _radius_at(1.0)
	var top := height_of(kind)
	if cherries > 0:
		_garnish_part(Shapes.tube(PackedVector3Array([Vector3(-rim - 0.012, top + 0.002, 0.012), Vector3(rim + 0.012, top + 0.002, 0.012)]), 0.0011, Blocks.material("#b08a3c r0.28 m1"), 6))
		_garnish_part(Shapes.sphere(Vector3.ONE * 0.007, Blocks.material("#b08a3c r0.28 m1"), 10), Vector3(rim + 0.013, top + 0.002, 0.012))
		for i: int in mini(cherries, 4):
			var x := (i - (mini(cherries, 4) - 1) / 2.0) * 0.0185
			_garnish_part(Shapes.sphere(Vector3(0.018, 0.0165, 0.018), Blocks.material("#8a0f1a r0.12"), 16), Vector3(x, top + 0.002, 0.012))
	for i: int in mini(lemons, 3):
		var wheel := lemon_wheel()
		var turn := -0.7 - i * 0.6
		wheel.position = Vector3(cos(turn) * rim, top + 0.004, sin(turn) * -rim)
		wheel.rotation = Vector3(0, turn + PI / 2.0, 0.0)
		wheel.rotate_object_local(Vector3.UP, PI / 2.0)
		_garnish.add_child(wheel)
	var scoops := 0
	for i: int in extras.size():
		match extras[i]:
			"scoop_vanilla", "scoop_chocolate", "scoop_strawberry":
				var color: String = {"scoop_vanilla": "#f4e6bc r0.7", "scoop_chocolate": "#6a4028 r0.7", "scoop_strawberry": "#eeaeb0 r0.7"}[extras[i]]
				var ball := Shapes.sphere(Vector3(0.052, 0.046, 0.052), Blocks.material(color), 18)
				_garnish_part(ball, _scoop_spot(scoops))
				scoops += 1
			"whip":
				var peak := _scoop_spot(maxi(scoops - 1, 0)) + Vector3(0, 0.017 if scoops > 0 else 0.0, 0)
				if scoops > 1:
					peak = (_scoop_spot(0) + _scoop_spot(1)) / 2.0 + Vector3(0, 0.017, 0)
				_garnish_part(Shapes.lathe(PackedVector2Array([Vector2(0, -0.004), Vector2(0.019, 0), Vector2(0.021, 0.004), Vector2(0.015, 0.009), Vector2(0.016, 0.012), Vector2(0.009, 0.018), Vector2(0.009, 0.02),
						Vector2(0.003, 0.028), Vector2(0, 0.031)]), Blocks.material("#fbf7ec r0.75"), 14), peak)
			"lime":
				var wedge := lemon_wheel("lime")
				wedge.position = Vector3(cos(-0.7 - i * 0.6) * rim, top + 0.004, sin(-0.7 - i * 0.6) * -rim)
				wedge.rotation.y = -0.7 - i * 0.6
				_garnish.add_child(wedge)
			_:
				var trim := HotelGlass.garnish(extras[i])
				var turn := -0.5 - i * 0.9
				trim.position = Vector3(cos(turn) * rim * 0.9, top, sin(turn) * -rim * 0.9)
				trim.rotation.y = turn
				_garnish.add_child(trim)


## Scoops sit on the rim of a glass, or side by side in a dish.
func _scoop_spot(i: int) -> Vector3:
	if kind == "dish":
		return Vector3([-0.022, 0.022, 0.0][i % 3], 0.079 + 0.034 * float(i / 2), [0.004, -0.004, 0.0][i % 3])
	return Vector3(0.006 * (i % 2), height_of(kind) - 0.004 + 0.034 * i, 0)


func _garnish_part(mesh: Mesh, at := Vector3.ZERO) -> void:
	var node := _add(mesh, null, _garnish)
	node.position = at


## A slice of lemon standing on its edge, facing z.
static func lemon_wheel(fruit := "lemon") -> Node3D:
	var root := Node3D.new()
	BarMesh.once(fruit + " wheel", root, func() -> void: _cut_lemon(root, fruit))
	return root


static func _cut_lemon(root: Node3D, fruit := "lemon") -> void:
	var lime := fruit == "lime"
	var peel := Shapes.lathe(PackedVector2Array([Vector2(0.0195, -0.002), Vector2(0.021, -0.0015), Vector2(0.021, 0.0015), Vector2(0.0195, 0.002)]), Blocks.material("#4f8a2a r0.4" if lime else "#e8b81c r0.4"), 24)
	var pith := Shapes.lathe(PackedVector2Array([Vector2(0, -0.0018), Vector2(0.0198, -0.0018), Vector2(0.0198, 0.0018), Vector2(0, 0.0018)]), Blocks.material("#f6efcf r0.5"), 24)
	var segment := PackedVector2Array([Vector2(0, 0.0025)])
	for i: int in 6:
		var angle := lerpf(-0.31, 0.31, i / 5.0)
		segment.append(Vector2(sin(angle), cos(angle)) * 0.0178)
	var wedge := Shapes.prism(segment, 0.0042, Blocks.material("#b4d468 r0.25" if lime else "#f0d04a r0.25"))
	for flat: Mesh in [peel, pith]:
		var node := MeshInstance3D.new()
		node.mesh = flat
		node.rotation.x = PI / 2.0
		root.add_child(node)
	for i: int in 8:
		var piece := MeshInstance3D.new()
		piece.mesh = wedge
		piece.rotation.z = TAU * i / 8.0
		root.add_child(piece)


## Cubes pile up in rings of three, or two where the glass is narrow.
func _cube_spot(i: int) -> Vector3:
	var inside := outline(kind, true)
	var bottom := inside[1].y
	var each := 2 if inside[1].x < 0.0325 else 3
	if kind == "coupe":
		bottom += 0.004
	var layer := i / each
	var angle := TAU * (i % each) / each + layer * 0.9
	var out := 0.0135 if each == 2 else 0.0165
	return Vector3(cos(angle) * out, bottom + CUBE * (0.58 + layer * 1.02), sin(angle) * out)


static func _blend(parts: Array[Dictionary]) -> Dictionary:
	var ounces := 0.0
	var weight := 0.0
	var stops := 0.0
	var light := Vector3.ZERO
	for part: Dictionary in parts:
		var tint := (part.tint as Color).srgb_to_linear()
		var pull := float(part.oz) * float(part.stops)
		ounces += float(part.oz)
		stops += pull
		weight += pull
		light += Vector3(log(maxf(tint.r, 0.004)), log(maxf(tint.g, 0.004)), log(maxf(tint.b, 0.004))) * pull
	if weight <= 0.0:
		return {"tint": Color.WHITE, "stops": 0.04, "oz": ounces}
	light /= weight
	return {"tint": Color(exp(light.x), exp(light.y), exp(light.z)).linear_to_srgb(), "stops": stops / ounces, "oz": ounces}


static func _slice(a: Vector2, b: Vector2) -> float:
	return PI * absf(b.y - a.y) * (a.x * a.x + a.x * b.x + b.x * b.x) / 3.0 / OUNCE


func _height_for(ounces: float) -> float:
	var points := outline(kind, true)
	var left := ounces
	for i: int in points.size() - 1:
		var room := _slice(points[i], points[i + 1])
		if left <= room:
			# The slice is a cone, so halve toward the right height.
			var low := 0.0
			var high := 1.0
			for step: int in 9:
				var middle := (low + high) / 2.0
				if _slice(points[i], points[i].lerp(points[i + 1], middle)) < left:
					low = middle
				else:
					high = middle
			return lerpf(points[i].y, points[i + 1].y, high)
		left -= room
	return points[-1].y


func _radius_at(height: float) -> float:
	var points := outline(kind, true)
	for i: int in range(1, points.size()):
		if height <= points[i].y:
			return lerpf(points[i - 1].x, points[i].x, inverse_lerp(points[i - 1].y, points[i].y, height))
	return points[-1].x
