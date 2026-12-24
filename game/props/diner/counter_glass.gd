class_name DinerCounterGlass
extends Node3D
## A soda glass, sundae dish or coffee cup and what is in it.
##
## `made` says all there is to know, in plain values that can be saved:
## {"glass": "bell", "layers": [["#2a0d05", 0.7, 0.0], ...], "foam": 0.1, "ice": 3,
##  "scoops": ["vanilla"], "sauce": "chocolate", "cream": true, "cherry": 1, "nuts": true,
##  "straw": true, "banana": true}
## A layer has a color, its share of the glass's height and how creamy it is, from the bottom up.

const DRINK := preload("res://game/props/diner/counter_drink.gdshader")
const MOST_LAYERS := 6
const FLAVORS: Dictionary[String, String] = {"vanilla": "#f6e8c4", "chocolate": "#6d4126", "strawberry": "#ee9fa6"}
const SAUCES: Dictionary[String, String] = {"chocolate": "#321509", "strawberry": "#b5162a", "cherry": "#8e0c1c", "vanilla": "#d9a94e", "butterscotch": "#c07a22"}

## The outline of each glass, then of the room inside it, as [radius, height].
const SHAPES: Dictionary[String, Array] = {
	"bell": [
		[[0, 0], [0.027, 0], [0.029, 0.002], [0.027, 0.01], [0.026, 0.02], [0.0275, 0.045], [0.031, 0.075], [0.0365, 0.1], [0.0385, 0.12], [0.0385, 0.14],
				[0.0375, 0.1405], [0.037, 0.121], [0.035, 0.101], [0.0295, 0.076], [0.026, 0.046], [0.0245, 0.02], [0, 0.013]],
		[[0, 0.0135], [0.024, 0.0205], [0.0255, 0.046], [0.029, 0.076], [0.0345, 0.101], [0.0365, 0.121], [0.0368, 0.138]]],
	"tall": [
		[[0, 0], [0.036, 0], [0.0375, 0.002], [0.034, 0.005], [0.013, 0.009], [0.009, 0.015], [0.0115, 0.021], [0.019, 0.027], [0.0225, 0.04], [0.0265, 0.09], [0.034, 0.15],
				[0.0395, 0.178], [0.041, 0.186], [0.0398, 0.187], [0.0325, 0.151], [0.025, 0.09], [0.021, 0.041], [0.0165, 0.031], [0, 0.0285]],
		[[0, 0.029], [0.0163, 0.0315], [0.0205, 0.041], [0.0245, 0.09], [0.032, 0.151], [0.0388, 0.185]]],
	"tulip": [
		[[0, 0], [0.037, 0], [0.0385, 0.002], [0.035, 0.005], [0.013, 0.01], [0.0085, 0.02], [0.012, 0.03], [0.026, 0.038], [0.037, 0.055], [0.04, 0.075], [0.046, 0.094], [0.056, 0.103],
				[0.0555, 0.1042], [0.0445, 0.0955], [0.0385, 0.076], [0.0353, 0.056], [0.0247, 0.0405], [0, 0.036]],
		[[0, 0.0365], [0.0242, 0.041], [0.0348, 0.0565], [0.038, 0.076], [0.044, 0.0955]]],
	"boat": [
		[[0, 0], [0.034, 0], [0.036, 0.003], [0.029, 0.009], [0.031, 0.014], [0.045, 0.024], [0.053, 0.04], [0.0555, 0.05], [0.0545, 0.0505], [0.0515, 0.041], [0.0435, 0.026], [0.03, 0.0165], [0, 0.0155]],
		[[0, 0.016], [0.03, 0.017], [0.043, 0.0265], [0.051, 0.0415], [0.0535, 0.049]]],
	"can": [ # The steel cup of the mixer.
		[[0, 0], [0.035, 0], [0.038, 0.003], [0.04, 0.02], [0.0455, 0.1], [0.049, 0.165], [0.0505, 0.166], [0.0505, 0.169], [0.0475, 0.169], [0.044, 0.1], [0.0385, 0.02], [0, 0.005]],
		[[0, 0.0055], [0.038, 0.0205], [0.0435, 0.1], [0.0468, 0.163]]],
	"cup": [
		[[0, 0.018], [0.0225, 0.018], [0.024, 0.02], [0.027, 0.024], [0.035, 0.036], [0.0395, 0.055], [0.0405, 0.0845], [0.0385, 0.0868], [0.0355, 0.084], [0.034, 0.055], [0.029, 0.04], [0, 0.0315]],
		[[0, 0.032], [0.0285, 0.0405], [0.0338, 0.055], [0.0352, 0.082]]],
}
const BOAT := Vector2(0.92, 1.95) # How far the boat is drawn out, turned to lie along x.

static var _shared: Dictionary[String, Mesh] = {}

var made: Dictionary = {}
## How much is left, from 1 to 0.
var left := 1.0

var _body: MeshInstance3D
var _top: MeshInstance3D
var _trim: MeshInstance3D
var _kind := ""
var _trim_key := ""
var _paints: Array[ShaderMaterial] = []


static func make(contents: Dictionary, how_much := 1.0) -> DinerCounterGlass:
	var glass := DinerCounterGlass.new()
	glass.made = contents
	glass.left = how_much
	glass.refresh()
	return glass


static func outline(kind: String, inside: bool) -> PackedVector2Array:
	var points := PackedVector2Array()
	for point: Array in SHAPES[kind][1 if inside else 0]:
		points.append(Vector2(point[0], point[1]))
	return points


static func height_of(kind: String) -> float:
	var tallest := 0.0
	for point: Vector2 in outline(kind, false):
		tallest = maxf(tallest, point.y)
	return tallest


## The height of the drink itself, without foam, above the table.
func level() -> float:
	var inside := outline(_kind, true)
	return lerpf(inside[0].y, inside[-1].y, minf(filled() * left, 1.0))


## The share of the glass that is full, from 0 to 1, without foam.
func filled() -> float:
	var sum := 0.0
	for layer: Array in made.get("layers", []):
		sum += float(layer[1])
	return sum


func radius_at(height: float) -> float:
	var points := outline(_kind, true)
	for i: int in range(1, points.size()):
		if height <= points[i].y:
			return lerpf(points[i - 1].x, points[i].x, inverse_lerp(points[i - 1].y, points[i].y, height))
	return points[-1].x


## Fits everything to `made`. Cheap enough to call in every frame while something pours.
func refresh() -> void:
	var kind := String(made.get("glass", "bell"))
	if kind != _kind:
		_build(kind)
	var layers: Array = made.get("layers", [])
	var deep := filled() * left > 0.004
	_body.visible = deep
	_top.visible = deep
	var room := outline(kind, true)
	var low := room[0].y
	var high := room[-1].y
	var foam := minf(float(made.get("foam", 0.0)) * (high - low) * clampf(left * 2.0 - 1.0, 0.12, 1.0), high - level()) if deep else 0.0
	if deep:
		var colors: Array[Vector4] = []
		var tops := PackedFloat32Array()
		var sum := 0.0
		for layer: Array in layers.slice(0, MOST_LAYERS):
			var tint := Color(String(layer[0])).srgb_to_linear()
			sum += float(layer[1])
			colors.append(Vector4(tint.r, tint.g, tint.b, layer[2]))
			tops.append(lerpf(low, high, sum * left))
		var count := colors.size()
		while colors.size() < MOST_LAYERS:
			colors.append(colors[-1])
			tops.append(1.0)
		for paint: ShaderMaterial in _paints:
			paint.set_shader_parameter(&"bands", colors)
			paint.set_shader_parameter(&"tops", tops)
			paint.set_shader_parameter(&"count", count)
			paint.set_shader_parameter(&"level", level())
			paint.set_shader_parameter(&"foam", foam)
			paint.set_shader_parameter(&"fizz", float(made.get("fizz", 0.0)))
		var across := radius_at(level() + foam) - 0.0004
		_top.position.y = level() + foam
		_top.scale = Vector3(across, 1, across) * (Vector3(BOAT.x, 1, BOAT.y) if kind == "boat" else Vector3.ONE)
	_dress(level() + foam if deep else low)


func _build(kind: String) -> void:
	for child: Node in get_children():
		child.free()
	_kind = kind
	_trim_key = ""
	_trim = null
	_paints.clear()
	var stretch := BOAT if kind == "boat" else Vector2.ONE
	if not _shared.has(kind):
		_shared[kind] = _cup_mesh() if kind == "cup" else Shapes.lathe(outline(kind, false), BarGlass.clear_glass(Color(0.9, 1.0, 1.0), 0.06) if kind != "can" else Blocks.material("#c3c8cb r0.22 m0.9"), 28, stretch)
		_shared[kind + " inside"] = Shapes.lathe(outline(kind, true), null, 28, stretch)
	if not _shared.has("disc"):
		_shared["disc"] = Shapes.lathe(PackedVector2Array([Vector2(1, 0), Vector2(0.5, 0), Vector2(0, 0)]), null, 28)
	for i: int in 2:
		var paint := ShaderMaterial.new()
		paint.shader = DRINK
		paint.set_shader_parameter(&"surface", i == 1)
		_paints.append(paint)
	_body = _add(_shared[kind + " inside"], _paints[0])
	_top = _add(_shared["disc"], _paints[1])
	var shell := _add(_shared[kind], null)
	for node: MeshInstance3D in [_body, _top, shell]:
		if kind == "boat":
			node.rotation.y = PI / 2.0


func _add(mesh: Mesh, paint: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = Prop.SMALL_REACH * 1.6
	add_child(node)
	return node


## What stands in the glass or on top of it, as one mesh that is made again only when it changes.
func _dress(surface: float) -> void:
	var step := snappedf(surface, 0.004)
	var parts: Array = [_kind, step, int(made.get("ice", 0)), made.get("scoops", []), made.get("sauce", ""), made.get("cream", false) and left > 0.7,
			int(made.get("cherry", 0)) if left > 0.7 else 0, made.get("nuts", false) and left > 0.45, made.get("straw", false), made.get("banana", false), snappedf(left, 0.25)]
	var key := str(parts)
	if key == _trim_key:
		return
	_trim_key = key
	if _trim != null:
		_trim.free()
		_trim = null
	if not _shared.has(key):
		var mesh := DinerCounterMesh.new()
		_dress_mesh(mesh, step)
		_shared[key] = mesh.build()
		if _shared.size() > 160: # Only what was mixed long ago goes.
			for old: String in _shared.keys():
				if old.begins_with("[") and old != key:
					_shared.erase(old)
					break
	if _shared[key].get_surface_count() > 0:
		_trim = _add(_shared[key], null)


func _dress_mesh(mesh: DinerCounterMesh, surface: float) -> void:
	var scoops: Array = made.get("scoops", [])
	var sauce_color := String(made.get("sauce", ""))
	var rim := height_of(_kind)
	var across := radius_at(minf(surface, rim))
	var has_cream: bool = made.get("cream", false) and left > 0.7
	var top := surface # Where the next thing on the pile goes.
	var middle := Vector3.ZERO
	if _kind == "boat":
		_fill_boat(mesh, scoops)
		return
	for i: int in mini(int(made.get("ice", 0)), 5):
		var angle := i * 2.4
		var cube := Vector3(cos(angle) * across * 0.45, surface - 0.004 - (i / 3) * 0.018, sin(angle) * across * 0.45)
		mesh.rounded(Vector3.ONE * 0.02, 0.004, cube, "#dfeef2 r0.08", Vector3(20 + i * 31, i * 77, 12 + i * 17))
	if _kind == "tulip" or _kind == "tall" or _kind == "bell" or _kind == "can":
		var size := minf(0.0305, radius_at(rim) * 0.84)
		if _kind == "can":
			size = 0.026
		var shown := ceili(scoops.size() * clampf(left * 1.15, 0.0, 1.0))
		var base := maxf(surface - size * 0.75, outline(_kind, true)[0].y + 0.002)
		for i: int in shown:
			var part_left := lerpf(0.72, 1.0, left)
			var at := Vector3(0.004 * sin(i * 2.6 + 1.0), base + i * size * 1.22, 0.004 * cos(i * 2.6))
			if _kind == "tulip" and scoops.size() > 1 and i < 2: # Two side by side, then one on top.
				at = Vector3(0.019 if i else -0.019, maxf(surface - 0.02, 0.045), 0.004 if i else -0.004)
				size = 0.0275
			elif _kind == "tulip" and i >= 2:
				at = Vector3(0, base + size * 1.0, 0)
			mesh.scoop(size * part_left, at, Color(FLAVORS[String(scoops[i])]), i + scoops.size())
			if not sauce_color.is_empty():
				mesh.sauce(size * part_left, at, Color(SAUCES[sauce_color]), i)
			top = maxf(top, at.y + size * 1.62 * part_left)
	if has_cream:
		if scoops.is_empty() or _kind != "tulip":
			var low := maxf(surface - 0.002, top - 0.008)
			mesh.swirl(across * 0.96 if scoops.is_empty() else 0.021, 0.034, Vector3(0, low, 0))
			top = low + 0.032
		else:
			mesh.swirl(0.021, 0.028, Vector3(0, top - 0.007, 0.002))
			top += 0.02
	if made.get("nuts", false) and left > 0.45:
		for i: int in 14:
			var angle := i * 2.4
			var out := across * 0.42 * sqrt((i + 1) / 14.0)
			mesh.box(Vector3(0.0045, 0.002, 0.0032), middle + Vector3(cos(angle) * out, top - 0.004 - out * 0.85, sin(angle) * out), "#a8703a r0.8", Vector3(i * 41, i * 67, i * 23))
	for i: int in mini(int(made.get("cherry", 0)) if left > 0.7 else 0, 3):
		mesh.cherry(Vector3((i - (int(made.cherry) - 1) * 0.5) * 0.016 if int(made.cherry) > 1 else 0.0, top + 0.004, 0.002))
	if made.get("straw", false):
		var floor_y := outline(_kind, true)[0].y + 0.004
		mesh.straw(Vector3(-0.008, floor_y, 0.004), Vector3(radius_at(rim) * 0.86 + 0.01, rim + 0.052, -0.008))


func _fill_boat(mesh: DinerCounterMesh, scoops: Array) -> void:
	if made.get("banana", false) and left > 0.05:
		for side: float in [-1.0, 1.0]:
			if side > 0.0 and left < 0.5:
				continue
			var share := lerpf(0.35, 1.0, left)
			mesh.skin(10, 14, func(u: float, v: float) -> Vector3:
				var along := (v * share - 0.5) * 2.0
				var fat := 0.0125 * sqrt(maxf(1.0 - pow(absf(v - 0.5) * 2.0, 6.0), 0.0))
				var angle := u * TAU
				return Vector3(along * 0.092, 0.027 + 0.021 * along * along + cos(angle) * fat, side * (0.0345 - 0.009 * along * along) + sin(angle) * fat * 0.85),
				func(u: float, v: float) -> Color: return Color("f3e2ae") if cos(u * TAU) < 0.9 or sin(v * 60.0) < 0.6 else Color("d8bc7c"), "r0.5")
	var shown := ceili(scoops.size() * clampf(left * 1.1, 0.0, 1.0))
	for i: int in mini(shown, 3):
		var x := (i - (mini(scoops.size(), 3) - 1) / 2.0) * 0.049
		var at := Vector3(x, 0.026, 0.0)
		var size := 0.0265 * lerpf(0.75, 1.0, left)
		mesh.scoop(size, at, Color(FLAVORS[String(scoops[i])]), i * 3)
		var over: String = ["strawberry", "chocolate", "butterscotch"][i] if String(made.get("sauce", "")) == "all" else String(made.get("sauce", ""))
		if not over.is_empty():
			mesh.sauce(size, at, Color(SAUCES[over]), i * 2 + 1)
		if made.get("cream", false) and left > 0.7:
			mesh.swirl(0.0155, 0.02, at + Vector3(0, size * 1.62, 0))
		if i < int(made.get("cherry", 0)) and left > 0.7:
			mesh.cherry(at + Vector3(0, size * 1.62 + (0.021 if made.get("cream", false) else 0.006), 0), 0.008)
	if made.get("nuts", false) and left > 0.45:
		for i: int in 16:
			mesh.box(Vector3(0.0045, 0.002, 0.003), Vector3(sin(i * 2.4) * 0.065, 0.0665 + 0.006 * cos(i * 7.0), cos(i * 3.1) * 0.012), "#a8703a r0.8", Vector3(i * 41, i * 67, i * 23))


## The diner's thick cup on its saucer, cream with a turquoise line.
static func _cup_mesh() -> Mesh:
	var mesh := DinerCounterMesh.new()
	add_saucer(mesh)
	add_cup(mesh)
	return mesh.build()


static func add_saucer(mesh: DinerCounterMesh) -> void:
	var china := "#f4eddb r0.2"
	mesh.lathe([Vector2(0, 0), Vector2(0.042, 0), Vector2(0.044, 0.004), Vector2(0.062, 0.011), Vector2(0.0765, 0.018), Vector2(0.0775, 0.0205), Vector2(0.076, 0.021), Vector2(0.058, 0.0145), Vector2(0.036, 0.0115), Vector2(0.03, 0.0135), Vector2(0, 0.0135)], Vector3(0, 0, 0), china, Vector3.ZERO, 28)
	mesh.lathe([Vector2(0.0735, 0.0195), Vector2(0.0698, 0.0183)], Vector3(0, 0.0008, 0), "#2f9c95 r0.25", Vector3.ZERO, 28)


static func add_cup(mesh: DinerCounterMesh) -> void:
	var china := "#f4eddb r0.2"
	var points: Array[Vector2] = []
	points.assign(outline("cup", false))
	mesh.lathe(points, Vector3(0, -0.0045, 0), china, Vector3.ZERO, 28)
	mesh.lathe([Vector2(0.0403, 0.066), Vector2(0.0409, 0.0672), Vector2(0.0411, 0.0715), Vector2(0.0408, 0.0728)], Vector3(0, -0.0045, 0), "#2f9c95 r0.25", Vector3.ZERO, 28)
	mesh.skin(8, 12, func(u: float, v: float) -> Vector3: # The handle, thick enough for a truck driver.
		var bend := lerpf(0.15, PI - 0.05, v)
		var center := Vector3(0.036 + sin(bend) * 0.0265, 0.05 + cos(bend) * 0.0205, 0)
		var out := Vector3(sin(bend), cos(bend), 0)
		return center + out * cos(u * TAU) * 0.0048 + Vector3(0, 0, sin(u * TAU) * 0.0072),
		func(_u: float, _v: float) -> Color: return Color("f4eddb"), "r0.2")
