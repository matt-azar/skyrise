class_name RestFoyerHat
extends Prop
## A hat on its stand, to try on. All the wearer sees of it is an edge along the top of the
## view, except with the diver's helmet, which is seen from inside. Hats stay on this floor.

const WORN := ^"PersonneHat"
const HEAD := Vector2(0.92, 1.12) # Longer than it is wide.
const KINDS := {
	"top": {"name": "top hat", "paint": "#15151a r0.3", "band": "#4b2440 r0.6", "line": "You are a foot taller, and owe somebody money."},
	"boater": {"name": "boater", "paint": "#d8c08a r0.9", "band": "#14565c r0.6", "line": "It smells of a river, and of one good Sunday."},
	"plume": {"name": "plumed hat", "paint": "#4b2440 r0.8", "band": "#c79a4a r0.3 m0.8", "line": "People behind you at the opera sigh."},
	"bowler": {"name": "bowler", "paint": "#2a221c r0.8", "band": "#1a1512 r0.6", "line": "You feel punctual."},
	"toque": {"name": "chef's hat", "paint": "#f2eee2 r0.95", "band": "#f8f4ea r0.9", "line": "Something, somewhere, needs salt."},
	"diver": {"name": "diver's helmet", "paint": "#b8663c r0.28 m0.85", "band": "#b99a55 r0.28 m0.9", "line": "Quiet in here. Somebody has left a fish."},
}

@export_enum("top", "boater", "plume", "bowler", "toque", "diver") var sort := "top"

var _hat: Node3D
var _use: Interactable


static func worn(player: Player) -> String:
	var hat := player.camera.get_node_or_null(WORN)
	return String(hat.get_meta(&"sort")) if hat != null else ""


func _ready() -> void:
	add_to_group(&"rest_foyer_hats")
	var stand := 0.1 if sort != "diver" else 0.0
	if stand > 0.0:
		lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.045, 0.012), Vector2(0.01, 0.02), Vector2(0.008, 0.08), Vector2(0.05, 0.1), Vector2(0.07, 0.13), Vector2(0.03, 0.155), Vector2(0, 0.157)], Vector3.ZERO, "rest_wood_loose")
	_hat = pivot(Vector3(0, stand, 0))
	_draw(sort, _hat)
	HotelPaper.merge(_hat)
	_use = handle("", Vector3(0.34, 0.34, 0.34), Vector3(0, stand + 0.12, 0), _swap)
	_show()
	Blocks.light_from_probes(self)


func _swap(player: Player) -> void:
	var before := worn(player)
	take_off(player)
	if before != sort:
		put_on(player, sort)
		Captions.say(self, KINDS[sort].line)
	sound("hotel_coat", Vector3(0, 0.2, 0), -14.0, 1.4 if sort != "diver" else 0.7)
	get_tree().call_group(&"rest_foyer_hats", &"_show")


static func take_off(player: Player) -> void:
	var old := player.camera.get_node_or_null(WORN)
	if old != null:
		player.camera.remove_child(old)
		old.queue_free()


static func put_on(player: Player, which: String) -> void:
	var root := Node3D.new()
	root.name = String(WORN)
	root.set_meta(&"sort", which)
	player.camera.add_child(root)
	var about: Dictionary = KINDS[which]
	if which == "diver":
		_porthole(root)
	else:
		var edge := PackedVector2Array([Vector2(0.1, 0.012), Vector2(0.165, 0.0), Vector2(0.172, 0.006), Vector2(0.165, 0.012), Vector2(0.1, 0.02)])
		if which == "toque":
			edge = PackedVector2Array([Vector2(0.112, 0.0), Vector2(0.12, 0.0), Vector2(0.121, 0.09), Vector2(0.112, 0.09)])
		_piece(root, Shapes.lathe(edge, Blocks.material(about.paint), 40, HEAD), Vector3(0, 0.088 if which != "toque" else 0.078, 0.0))
		if which == "plume":
			var fall: Array[Vector3] = []
			for i: int in 9:
				fall.append(Vector3(0.12 + 0.05 * sin(i * 0.3), 0.1 - i * i * 0.0014, -0.1 - 0.02 * i))
			for i: int in 8:
				var barb := _piece(root, Shapes.sphere(Vector3(0.012, 0.05, 0.035), Blocks.material("#1f8a86 r0.8" if i % 2 == 0 else "#c79a4a r0.8"), 8), fall[i])
				barb.rotation = Vector3(i * 0.6, 0.3, 0.5)
	for mesh: Node in root.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hide_it := func(using: bool) -> void: root.visible = not using
	player.station_changed.connect(hide_it)
	root.tree_exiting.connect(func() -> void:
		if player.station_changed.is_connected(hide_it):
			player.station_changed.disconnect(hide_it))


## The round window of the helmet, from inside.
static func _porthole(root: Node3D) -> void:
	var wall := _piece(root, Shapes.lathe(PackedVector2Array([Vector2(0.101, 0), Vector2(0.34, 0), Vector2(0.34, 0.01), Vector2(0.101, 0.01), Vector2(0.101, 0)]), Blocks.material("#3a2216 r0.7 m0.4"), 48), Vector3(0, 0, -0.13))
	wall.rotation.x = PI / 2.0
	var rim := _piece(root, Shapes.lathe(PackedVector2Array([Vector2(0.097, 0), Vector2(0.11, 0), Vector2(0.11, 0.012), Vector2(0.097, 0.012), Vector2(0.097, 0)]), Blocks.material("#b99a55 r0.28 m0.9 g0.05"), 48), Vector3(0, 0, -0.126))
	rim.rotation.x = PI / 2.0
	for i: int in 8:
		var turn := (i + 0.5) * TAU / 8.0
		_piece(root, Shapes.sphere(Vector3.ONE * 0.009, Blocks.material("#b99a55 r0.28 m0.9"), 8), Vector3(cos(turn) * 0.118, sin(turn) * 0.118, -0.116))


static func _piece(parent: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node


func _show() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var mine := player != null and worn(player) == sort
	_hat.visible = not mine
	_use.prompt = ("Put back the " if mine else "Try on the ") + String(KINDS[sort].name)


func _exit_tree() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and worn(player) == sort:
		take_off(player)


static func _draw(which: String, parent: Node3D) -> void:
	var about: Dictionary = KINDS[which]
	var outline := PackedVector2Array()
	match which:
		"top":
			outline = [Vector2(0.09, 0.0), Vector2(0.15, 0.004), Vector2(0.154, 0.014), Vector2(0.1, 0.008), Vector2(0.095, 0.02), Vector2(0.09, 0.1), Vector2(0.102, 0.185), Vector2(0, 0.188)]
		"boater":
			outline = [Vector2(0.09, 0.0), Vector2(0.158, 0.0), Vector2(0.158, 0.008), Vector2(0.1, 0.008), Vector2(0.098, 0.085), Vector2(0, 0.088)]
		"plume":
			outline = [Vector2(0.09, 0.0), Vector2(0.17, 0.018), Vector2(0.196, 0.05), Vector2(0.194, 0.054), Vector2(0.165, 0.026), Vector2(0.1, 0.01), Vector2(0.095, 0.06), Vector2(0.07, 0.1), Vector2(0, 0.108)]
		"bowler":
			outline = [Vector2(0.09, 0.0), Vector2(0.138, 0.006), Vector2(0.145, 0.02), Vector2(0.14, 0.018), Vector2(0.1, 0.006), Vector2(0.097, 0.05), Vector2(0.085, 0.095), Vector2(0.05, 0.122), Vector2(0, 0.13)]
		"toque":
			outline = [Vector2(0.092, 0.0), Vector2(0.097, 0.0), Vector2(0.097, 0.09), Vector2(0.118, 0.13), Vector2(0.138, 0.19), Vector2(0.125, 0.235), Vector2(0.07, 0.255), Vector2(0, 0.258)]
		_:
			_piece(parent, Shapes.lathe(PackedVector2Array([Vector2(0.15, 0), Vector2(0.155, 0.02), Vector2(0.115, 0.05), Vector2(0.12, 0.07), Vector2(0.145, 0.13), Vector2(0.148, 0.19), Vector2(0.125, 0.26), Vector2(0.07, 0.305), Vector2(0, 0.317)]), Blocks.material(about.paint), 32), Vector3.ZERO)
			for window: Vector3 in [Vector3(0, 0.18, 0.125), Vector3(0.13, 0.18, 0.02), Vector3(-0.13, 0.18, 0.02)]:
				var facing := Basis.looking_at(-Vector3(window.x, 0, window.z).normalized(), Vector3.UP) * Basis(Vector3.RIGHT, PI / 2.0)
				var ring := _piece(parent, Shapes.lathe(PackedVector2Array([Vector2(0.044, 0), Vector2(0.062, 0), Vector2(0.06, 0.032), Vector2(0.046, 0.034), Vector2(0.044, 0.02)]), Blocks.material(about.band), 24), Vector3.ZERO)
				ring.transform = Transform3D(facing, window)
				var pane := _piece(parent, Shapes.lathe(PackedVector2Array([Vector2(0.045, 0), Vector2(0, 0.004)]), Blocks.material("#1c3038 r0.05 m0.3"), 20), Vector3.ZERO)
				pane.transform = Transform3D(facing, window + Vector3(window.x, 0, window.z).normalized() * 0.022)
			return
	_piece(parent, Shapes.lathe(outline, Blocks.material(about.paint), 32, HEAD), Vector3.ZERO)
	var low := 0.012 if which != "toque" else 0.002
	_piece(parent, Shapes.lathe(PackedVector2Array([Vector2(0.1015, low), Vector2(0.0985, low + (0.034 if which != "toque" else 0.085))]), Blocks.material(about.band), 28, HEAD), Vector3.ZERO)
	if which == "plume":
		for i: int in 5: # Three peacock feathers and two of gold.
			for k: int in 8:
				var t := k / 7.0
				var barb := _piece(parent, Shapes.sphere(Vector3(0.014, 0.05, 0.05), Blocks.material("#1f8a86 r0.8" if i % 2 == 0 else "#c79a4a r0.8"), 8), Vector3(0.09 + 0.05 * t + i * 0.006, 0.05 + 0.15 * sin(t * 2.6) - 0.02 * i, 0.07 - 0.24 * t + i * 0.012))
				barb.rotation = Vector3(-t * 2.2, 0.2 * i, 0.3)
	elif which == "toque":
		for i: int in 10: # Pleats.
			var turn := i * TAU / 10.0
			_piece(parent, Shapes.tube(PackedVector3Array([Vector3(sin(turn) * 0.092, 0.09, cos(turn) * 0.112), Vector3(sin(turn) * 0.112, 0.13, cos(turn) * 0.134), Vector3(sin(turn) * 0.129, 0.19, cos(turn) * 0.156)]), 0.006, Blocks.material("#ffffff r0.95"), 5), Vector3.ZERO)
