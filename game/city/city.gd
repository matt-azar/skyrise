@tool
class_name City
extends Node3D
## Manhattan around the tower: real buildings, streets, park and rivers.
##
## The meshes come from scripts/city. Everything here is on its own render
## layer, so the skylight falls on the city and cannot leak indoors.

const OUTDOORS := 2
const BLOCKS := "res://game/city/generated/blocks.scn"

const EDGE := 14000.0 ## Farther than any building.

## How far from the tower the windows have come on that the finale lights, in meters.
var woken := 0.0

var _buildings: Array = []
var _boxes: Array[AABB] = []


func _ready() -> void:
	if ResourceLoader.exists(BLOCKS): # Missing only while scripts/city rebuilds it.
		add_child((load(BLOCKS) as PackedScene).instantiate())
	_add_ground()
	for node: Node in find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).layers = OUTDOORS
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if node.name.begins_with("Buildings"):
			node.add_to_group(&"city_walls")


## Windows come on all over the city, as far as this from the tower. They do in the last
## level of the finale, and stay on afterward. `hush` from 0 to 1 puts out the others.
func wake(meters: float, hush := 0.0) -> void:
	woken = meters
	for node: Node in get_tree().get_nodes_in_group(&"city_walls"):
		var walls := (node as MeshInstance3D).mesh.surface_get_material(0) as ShaderMaterial
		walls.set_shader_parameter(&"woken", meters)
		walls.set_shader_parameter(&"hush", hush)
		break # All share one.


func _add_ground() -> void:
	# Manhattan is a long strip between two rivers. At this width its shores run
	# nearly straight along the avenues.
	_plane("Pavement", Rect2(-1400, -9000, 3370, 18000), -0.15, _plain(Color(0.115, 0.112, 0.108)))
	_plane("NewJersey", Rect2(-9000, -9000, 6250, 18000), -0.3, _plain(Color(0.05, 0.055, 0.06)))
	_plane("Queens", Rect2(2720, -9000, 7000, 18000), -0.3, _plain(Color(0.05, 0.055, 0.06)))
	var water := ShaderMaterial.new()
	water.shader = load("res://game/city/water.gdshader")
	_plane("Rivers", Rect2(-9000, -9000, 18720, 18000), -2.0, water)
	var corner := CityBuilder.PARK[0]
	_plane("ParkLawn", Rect2(corner.x, -4190, CityBuilder.PARK[1].x - corner.x, 4190 + corner.y), -0.05,
			_plain(Color(0.05, 0.065, 0.04)))
	for lake: Rect2 in [Rect2(-80, -1330, 340, 200), Rect2(445, -415, 110, 170)]:
		var disc := CylinderMesh.new()
		disc.top_radius = 0.5
		disc.bottom_radius = 0.5
		disc.height = 0.02
		disc.material = water
		var node := MeshInstance3D.new()
		node.name = "Lake"
		node.mesh = disc
		node.position = Vector3(lake.get_center().x, 0.05, lake.get_center().y)
		node.scale = Vector3(lake.size.x, 1, lake.size.y)
		add_child(node)


func _plane(id: String, area: Rect2, height: float, material: Material) -> void:
	var mesh := PlaneMesh.new()
	mesh.size = area.size
	mesh.material = material
	var node := MeshInstance3D.new()
	node.name = id
	node.mesh = mesh
	node.position = Vector3(area.get_center().x, height, area.get_center().y)
	add_child(node)


func _plain(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	return material


## Finds the building a ray meets first, for dev mode. Returns point, box and
## about, or nothing. It tests footprints, so setbacks count as solid.
func pick(from: Vector3, direction: Vector3) -> Dictionary:
	if _buildings.is_empty():
		_buildings = Building.read_json("res://data/city/buildings.json").buildings
		for building: Array in _buildings:
			var box := AABB(Vector3(building[3][0] / 10.0, 0, building[3][1] / 10.0), Vector3(0, building[2], 0))
			for point: Vector2 in CityBuilder.points_of(building[3]):
				box = box.expand(Vector3(point.x, 0, point.y))
			_boxes.append(box)
	var best := INF
	var result: Dictionary = {}
	for i: int in _boxes.size():
		var entry: Variant = _boxes[i].intersects_ray(from, direction)
		if entry == null or from.distance_to(entry) >= best:
			continue
		var distance := _hit_prism(CityBuilder.points_of(_buildings[i][3]), _buildings[i][2], from, direction)
		if distance < best:
			best = distance
			result = {"point": from + direction * distance, "box": _boxes[i], "about": {
				"kind": "city",
				"nyc_building": int(_buildings[i][0]),
				"year": int(_buildings[i][1]),
				"height": _buildings[i][2],
				"style": CityBuilder.Style.keys()[CityBuilder.style_of(_buildings[i][1], _buildings[i][2])].to_lower(),
				"source": "tools/city/city_builder.gd",
			}}
	return result


func _hit_prism(ring: PackedVector2Array, height: float, from: Vector3, direction: Vector3) -> float:
	var best := INF
	var start := Vector2(from.x, from.z)
	var way := Vector2(direction.x, direction.z)
	for i: int in ring.size():
		var a := ring[i]
		var edge := ring[(i + 1) % ring.size()] - a
		var turn := way.cross(edge)
		if absf(turn) < 0.000001:
			continue
		var along := (a - start).cross(edge) / turn
		var across := (a - start).cross(way) / turn
		if along > 0.0 and along < best and across >= 0.0 and across <= 1.0:
			var y := from.y + direction.y * along
			if y >= 0.0 and y <= height:
				best = along
	if direction.y < 0.0 and from.y > height:
		var along := (height - from.y) / direction.y
		if along < best and Geometry2D.is_point_in_polygon(start + way * along, ring):
			best = along
	return best
