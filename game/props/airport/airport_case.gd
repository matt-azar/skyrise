class_name AirportCase
extends Held
## A piece of luggage from data/airport/cases.json. It can be carried, X-rayed, weighed
## and sent round again, and F sets it down and opens it.
##
## Shut, it lies flat with its handle toward +Z. The lid is hinged along the back.

const CASES := "res://data/airport/cases.json"
const YOURS := "yours"

static var _all: Dictionary = {}

var about: Dictionary = {}
var lid: Node3D
var tray: Node3D

var _latch: Interactable


static func all() -> Dictionary:
	if _all.is_empty():
		_all = Building.read_json(CASES)
	return _all


func _init(which := "grey") -> void:
	about = all()[which]
	var shape: Array = about.size
	super(StringName("airport_case:" + which), about.title, Vector3(shape[0], shape[1], shape[2]))
	verb = "Open"
	mass = 3.0
	data = {"case": which, "kg": float(about.kg), "metal": bool(about.get("metal", false))}
	pose = Transform3D(Basis.from_euler(Vector3(PI / 2.0, PI, 0.12)), Vector3(0.40, -0.52 + size.z * 0.15, -0.62))
	on_use = open_before
	_build()


func which() -> String:
	return data.case


## What the paper tag says.
func tag() -> String:
	if which() != YOURS:
		return "The tag says: " + String(about.tag)
	var airport := Airport.of(self)
	var flight := String(airport.booking().get("flight", "")) if airport != null else ""
	return "The tag has no name on it." if flight.is_empty() else "The tag has no name on it, only a flight number, %s." % flight


func _enter_tree() -> void:
	# Lying on the floor or a table, it opens where it is.
	var lying := get_parent() as Hands.Dropped
	_latch.enabled = lying != null
	_latch.collision_layer = Interactable.LAYER if lying != null else 0


func _build() -> void:
	var trim: String = about.trim
	tray = Node3D.new()
	add_child(tray)
	lid = Node3D.new()
	lid.position = Vector3(0, size.y * 0.5, -size.z / 2.0)
	add_child(lid)
	_half(tray, Vector3.ZERO, false)
	_half(lid, Vector3(0, 0, size.z / 2.0), true)
	var weld := Office80Weld.new()
	var front := size.z / 2.0
	if about.look != "box":
		for side: float in [-1.0, 1.0]:
			weld.box(Vector3(0.05, 0.045, 0.016), Vector3(side * size.x * 0.3, size.y * 0.5 - 0.02, front + 0.004), trim, Vector3.ZERO, 0.004)
		weld.tube(Office80Weld.rounded(PackedVector3Array([Vector3(-0.08, size.y * 0.4, front), Vector3(-0.08, size.y * 0.4, front + 0.045), Vector3(0.08, size.y * 0.4, front + 0.045), Vector3(0.08, size.y * 0.4, front)]), 0.03), 0.011, "#1a1817 r0.6")
		weld.box(Vector3(0.05, 0.002, 0.09), Vector3(0.1, size.y * 0.4 - 0.02, front + 0.05), "#ece6d2", Vector3(62, 14, 0))
	_put(tray, weld)
	if about.look in ["leather", "trunk"]:
		var over := Office80Weld.new()
		for side: float in [-1.0, 1.0]:
			over.box(Vector3(0.035, 0.006, size.z + 0.004), Vector3(side * size.x * 0.3, size.y * 0.5, size.z / 2.0), trim)
			for end: float in [0.0, 1.0]:
				over.box(Vector3(0.07, 0.05, 0.07), Vector3(side * (size.x / 2.0 - 0.031), size.y * 0.5 - 0.022, end * size.z + (0.031 if end == 0.0 else -0.031)), trim, Vector3.ZERO, 0.012)
		_put(lid, over)
	_latch = Interactable.new()
	_latch.prompt = "Open the " + title.to_lower()
	_latch.position = Vector3(0, size.y + 0.03, 0.02)
	Blocks.add_shape(_latch, "Shape", Vector3(size.x * 0.62, 0.07, size.z * 0.62), Vector3.ZERO)
	_latch.used.connect(func(_player: Player) -> void: AirportOpenCase.unpack(get_parent() as Hands.Dropped))
	add_child(_latch)


## A bottom or top half: four sides, an outer face and a lining.
func _half(parent: Node3D, middle: Vector3, over: bool) -> void:
	var weld := Office80Weld.new()
	var color: String = about.color
	var lining: String = about.lining
	var tall := size.y * 0.5
	var flip := -1.0 if over else 1.0
	var outer := tall if over else 0.0
	var wall := 0.014
	var bend: float = 0.03 if about.look == "hard" else 0.012
	weld.box(Vector3(size.x, wall, size.z), middle + Vector3(0, outer + flip * wall / 2.0, 0), color, Vector3.ZERO, 0.006)
	for side: float in [-1.0, 1.0]:
		weld.box(Vector3(wall + bend * 0.4, tall - 0.002, size.z), middle + Vector3(side * (size.x - wall - bend * 0.4) / 2.0, tall / 2.0, 0), color, Vector3.ZERO, bend * 0.25)
		weld.box(Vector3(size.x - 0.01, tall - 0.002, wall), middle + Vector3(0, tall / 2.0, side * (size.z - wall) / 2.0), color, Vector3.ZERO, 0.004)
	weld.box(Vector3(size.x - 0.04, 0.004, size.z - 0.03), middle + Vector3(0, outer + flip * (wall + 0.002), 0), lining)
	if about.look == "hard": # Ridges pressed into the shell.
		for i: int in 5:
			weld.box(Vector3(size.x * 0.86, 0.008, 0.014), middle + Vector3(0, outer - flip * 0.001, (i - 2) * size.z * 0.17), color, Vector3.ZERO, 0.003)
	elif about.look == "box" and over:
		weld.box(Vector3(size.x + 0.004, 0.004, 0.05), middle + Vector3(0, outer, 0), "#b58f5a r0.4")
	_put(parent, weld)


func _put(parent: Node3D, weld: Office80Weld) -> void:
	var node := Blocks.add_mesh(parent, "Shell", weld.done(), Vector3.ZERO)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC


## Sets it down in front of the player and opens it.
func open_before(player: Player) -> void:
	var hands := Hands.of(player)
	var ahead := -hands.global_basis.z
	var space := player.get_world_3d().direct_space_state
	var over := player.global_position + Vector3(ahead.x, 0, ahead.z).normalized() * 1.0 + Vector3.UP * 1.25
	var chest := player.global_position + Vector3.UP * 1.25
	var way := PhysicsRayQueryParameters3D.create(chest, over, 1, [player.get_rid()])
	var wall := space.intersect_ray(way)
	if not wall.is_empty(): # Not through a wall.
		over = chest.lerp(wall.position, 0.45)
	var down := PhysicsRayQueryParameters3D.create(over, over + Vector3.DOWN * 2.5, 1, [player.get_rid()])
	var hit := space.intersect_ray(down)
	var dropped := hands.put_down()
	if dropped == null:
		return
	var at: Vector3 = hit.position if not hit.is_empty() else player.global_position
	dropped.global_transform = Transform3D(Basis(Vector3.UP, player.yaw), at + Vector3.UP * 0.003)
	AirportOpenCase.unpack(dropped)
