class_name DeepMooring
extends Prop
## An iron ring and a small bell at a landing. Ring it, and the boat is there when
## you next look, wherever it was left.

@export var landing := "quay"

var _bell: Node3D
var _waters: DeepWaters


func _ready() -> void:
	_waters = DeepWaters.of(self)
	var place := _waters.landing(landing)
	var to_water := Vector2(place.at[0] - place.out[0], place.at[1] - place.out[1]).normalized()
	var edge := Vector3(to_water.x, 0, to_water.y)
	var along := Vector3(-edge.z, 0, edge.x)
	var post := edge * 0.62 + along * 1.25
	if landing == "island":
		post = along * 0.75
	Blocks.add_box(self, "Post", Vector3(0.16, 1.5, 0.16), post + Vector3(0, 0.75, 0), "deep_wood_own")
	cylinder(0.1, 0.04, post + Vector3(0, 1.52, 0), "#1c1f20 r0.5 m0.6")
	var ring: Array[Vector3] = []
	for i: int in 17:
		ring.append(post + edge * 0.1 + Vector3(0, 0.42 + sin(i * TAU / 16.0) * 0.09, 0) + along * cos(i * TAU / 16.0) * 0.09)
	tube(ring, 0.014, "#2a2320 r0.6 m0.5")
	tube([post + Vector3(0, 1.4, 0), post + Vector3(0, 1.48, 0) - edge * 0.2, post + Vector3(0, 1.42, 0) - edge * 0.26] as Array[Vector3], 0.012, "#1c1f20 r0.5 m0.6")
	_bell = pivot(post + Vector3(0, 1.4, 0) - edge * 0.26)
	lathe([Vector2(0.085, -0.15), Vector2(0.055, -0.1), Vector2(0.045, -0.03), Vector2(0.02, 0)] as Array[Vector2], Vector3.ZERO, "#8a7547 r0.36 m0.75", _bell)
	ball(0.018, Vector3(0, -0.14, 0), "#1c1f20 r0.5 m0.6", _bell)
	handle("Ring for the boat", Vector3(0.34, 0.5, 0.34), post + Vector3(0, 1.35, 0) - edge * 0.2, _on_used)
	# The name is painted on a board, as wide as the words need.
	var turn := atan2(-edge.x, -edge.z)
	var named := String(place.name).to_upper()
	var font := Lettering.font("serif_bold")
	var wide := font.get_string_size(named, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x / 64.0 * 0.055 + 0.11
	var board := rounded(Vector3(wide, 0.15, 0.028), 0.006, post + Vector3(0, 1.08, 0) - edge * 0.094, "#22302b r0.6")
	board.rotation.y = turn
	for side: float in [-1.0, 1.0]:
		var nail := ball(0.007, post + Vector3(0, 1.08, 0) - edge * 0.109 + along * side * (wide / 2.0 - 0.022), "#8a7547 r0.4 m0.7")
		nail.scale.z = 0.5
	var plate := words(named, 0.055, post + Vector3(0, 1.08, 0) - edge * 0.1095, Color("d8cda8"), "serif_bold")
	plate.rotation.y = turn
	plate.visibility_range_end = 9.0
	Blocks.light_from_probes(self)


func _on_used(_player: Player) -> void:
	sound("deep_bell", _bell.position, -4.0)
	var swing := create_tween()
	for i: int in 5:
		swing.tween_property(_bell, ^"rotation:x", (0.5 - i * 0.1) * (1 if i % 2 == 0 else -1), 0.16)
	swing.tween_property(_bell, ^"rotation:x", 0.0, 0.2)
	var boat := get_parent().get_node_or_null(^"Boat") as DeepBoat
	if boat == null or boat.in_use():
		return
	if boat.moored == landing:
		Captions.say(self, "The boat is right here.")
		return
	await swing.finished
	# It never comes while it, or this place, is being looked at.
	var place := _waters.landing(landing)
	var spot := Vector3(place.at[0], global_position.y, place.at[1])
	Captions.say(self, "The boat is on its way.", 4.0)
	var waited := 0.0
	while is_inside_tree() and waited < 30.0:
		var eye := get_viewport().get_camera_3d()
		if eye != null and eye.is_position_behind(spot) and (eye.is_position_behind(boat.global_position) or eye.global_position.distance_to(boat.global_position) > 14.0):
			break
		waited += get_process_delta_time()
		await get_tree().process_frame
	if is_inside_tree() and not boat.in_use():
		boat.come_to(landing)
		sound("deep_bump", to_local(spot), -8.0)
		_waters.note("rang")
