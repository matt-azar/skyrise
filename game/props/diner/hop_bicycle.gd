class_name DinerHopBicycle
extends Prop
## The Comet's delivery bicycle. It goes anywhere out of doors, and stands wherever
## the player gets off.

const BAR := Vector3(0, 1.0, -0.42)

var roll: DinerHopRoll

var _bike: Node3D
var _ride: Interactable
var _bell: Interactable


func _ready() -> void:
	remember()
	_bike = pivot(Vector3.ZERO)
	var made := part(mesh(), Vector3.ZERO, _bike)
	made.name = "Frame"
	_ride = handle("Ride the bicycle", Vector3(0.4, 0.7, 1.3), Vector3(0, 0.55, 0.05), _get_on)
	_bell = handle("Ring the bell", Vector3(0.16, 0.14, 0.14), BAR + Vector3(0.16, 0.05, 0.0), func(_player: Player) -> void: sound("diner_hop_bike_bell", BAR, -6.0))
	_park()
	set_process(false)


## It points at -Z, with its rider's middle at the origin.
static func mesh() -> Mesh:
	const PAINT := "#3fb5ac r0.3"
	const CREAM := "#f1e7d0 r0.4"
	const RUBBER := "#1c1d20 r0.85"
	const SHINE := "#c9ced1 r0.25 m0.9"
	var made := BowlingAssembly.new()
	var front := Vector3(0, 0.33, -0.66)
	var back := Vector3(0, 0.33, 0.42)
	for hub: Vector3 in [front, back]:
		for ring: Array in [[0.312, 0.022, RUBBER], [0.29, 0.012, CREAM]]:
			var path: Array[Vector3] = []
			for i: int in 33:
				path.append(hub + Vector3(0, cos(TAU * i / 32.0), sin(TAU * i / 32.0)) * float(ring[0]))
			made.tube(path, ring[1], ring[2], 7)
		made.cylinder(0.022, 0.09, hub, SHINE, Vector3(0, 0, 90), 10)
		for i: int in 14:
			var way := Vector3(0, cos(TAU * i / 14.0), sin(TAU * i / 14.0))
			made.tube([hub + Vector3(0.02 if i % 2 == 0 else -0.02, 0, 0), hub + way * 0.285], 0.0016, SHINE, 4)
		var guard: Array[Vector3] = []
		for i: int in 11:
			var turn := lerpf(-1.25, 1.5, i / 10.0)
			guard.append(hub + Vector3(0, cos(turn), sin(turn)) * 0.362)
		made.tube(guard, 0.024, PAINT, 8)
	var crank := Vector3(0, 0.3, -0.04)
	var saddle := Vector3(0, 0.78, 0.17)
	var neck := Vector3(0, 0.82, -0.47)
	made.tube([neck, Vector3(0, 0.68, -0.1), saddle + Vector3(0, -0.12, -0.03)], 0.019, PAINT)
	made.tube([neck + Vector3(0, -0.09, -0.02), Vector3(0, 0.52, -0.22), crank], 0.021, PAINT)
	made.tube([crank, saddle], 0.017, PAINT)
	made.rounded(Vector3(0.05, 0.13, 0.36), 0.022, Vector3(0, 0.64, -0.2), CREAM, Vector3(17, 0, 0)) # Tank
	for side: float in [-1.0, 1.0]:
		made.tube([crank, Vector3(side * 0.05, 0.31, 0.3), back + Vector3(side * 0.05, 0, 0)], 0.01, PAINT, 6)
		made.tube([saddle + Vector3(0, -0.1, 0), Vector3(side * 0.05, 0.6, 0.27), back + Vector3(side * 0.05, 0, 0)], 0.009, PAINT, 6)
		made.tube([neck + Vector3(side * 0.03, -0.12, -0.03), Vector3(side * 0.05, 0.6, -0.55), front + Vector3(side * 0.05, 0, 0)], 0.012, SHINE, 7)
		var bend := Curve3D.new() # The handlebar
		bend.add_point(neck + Vector3(0, 0.12, 0.02), Vector3.ZERO, Vector3(side * 0.08, 0.06, 0))
		bend.add_point(BAR + Vector3(side * 0.24, 0.035, 0.0), Vector3(side * -0.1, 0.01, -0.01), Vector3(side * 0.06, -0.004, 0.02))
		bend.add_point(BAR + Vector3(side * 0.31, 0.0, 0.2), Vector3(0, 0.01, -0.1))
		var bar: Array[Vector3] = []
		for i: int in 13:
			bar.append(bend.sample_baked(bend.get_baked_length() * i / 12.0))
		made.tube(bar, 0.011, SHINE)
		made.tube([BAR + Vector3(side * 0.3, 0.008, 0.13), BAR + Vector3(side * 0.312, -0.003, 0.24)], 0.017, CREAM)
		made.tube([crank + Vector3(side * 0.05, 0, 0), crank + Vector3(side * 0.06, -0.12 * side, 0.09 * side)], 0.009, SHINE, 6)
		made.rounded(Vector3(0.09, 0.022, 0.06), 0.008, crank + Vector3(side * 0.12, -0.12 * side, 0.09 * side), RUBBER)
	made.cylinder(0.09, 0.012, crank + Vector3(0.045, 0, 0), SHINE, Vector3(0, 0, 90), 20)
	made.rounded(Vector3(0.018, 0.14, 0.52), 0.008, Vector3(0.055, 0.32, 0.17), PAINT) # Chain guard
	made.ball(Vector3(0.2, 0.09, 0.27), saddle + Vector3(0, 0.05, 0.02), "#b81f2b r0.4")
	made.ball(Vector3(0.09, 0.06, 0.2), saddle + Vector3(0, 0.05, -0.12), "#b81f2b r0.4")
	made.lathe([Vector2(0.0, -0.05), Vector2(0.03, -0.035), Vector2(0.045, 0.0), Vector2(0.05, 0.025), Vector2(0.0, 0.03)], Vector3(0, 0.9, -0.56), SHINE, Vector3(-90, 0, 0), 16) # Lamp
	made.ball(Vector3(0.05, 0.04, 0.05), BAR + Vector3(0.15, 0.06, 0.0), SHINE, Vector3.ZERO, 12) # Bell
	# The crate behind, with the diner's name
	made.box(Vector3(0.24, 0.012, 0.34), Vector3(0, 0.72, 0.5), SHINE)
	for side: float in [-1.0, 1.0]:
		made.box(Vector3(0.012, 0.17, 0.34), Vector3(side * 0.14, 0.81, 0.5), "#a9743c r0.7")
		made.box(Vector3(0.29, 0.17, 0.012), Vector3(0, 0.81, 0.5 + side * 0.17), "#a9743c r0.7")
	made.text("Comet Diner", 0.075, Vector3(0.1475, 0.8, 0.5), "#f1e7d0 r0.6", "script", Vector3(0, 90, 0))
	made.text("Comet Diner", 0.075, Vector3(-0.1475, 0.8, 0.5), "#f1e7d0 r0.6", "script", Vector3(0, -90, 0))
	return made.build()


## On its stand, leaning a little.
func _park() -> void:
	_bike.transform = Transform3D(Basis(Vector3.BACK, 0.09), Vector3.ZERO)
	_ride.collision_layer = Interactable.LAYER
	_bell.collision_layer = Interactable.LAYER


func _get_on(player: Player) -> void:
	if is_instance_valid(roll):
		return
	if player.seat != null:
		player.stand()
	var there := player.global_position
	player.place(there, global_rotation.y, -0.12)
	_ride.collision_layer = 0
	_bell.collision_layer = 0
	_bike.hide()
	var ridden := Node3D.new()
	var frame := part(mesh(), Vector3.ZERO, ridden)
	frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	roll = DinerHopRoll.begin("bicycle", player, self, ridden)
	roll.ended.connect(_got_off.bind(player))
	sound("diner_hop_bike_bell", BAR, -10.0)
	fact("diner_bicycle")
	set_process(true)


func _process(_delta: float) -> void:
	if not is_instance_valid(roll):
		set_process(false)
	elif roll.player.global_position.x > 4.75 and roll.player.global_position.z > -15.0:
		Captions.say(self, "No riding in the diner. Mel is firm on it.", 3.0)
		roll.end()


func _got_off(player: Player) -> void:
	roll = null
	set_process(false)
	if is_instance_valid(player):
		var at := player.global_position
		# Beside the rider, on whichever side is open, and never in the elevator's way.
		var side := Vector3.RIGHT.rotated(Vector3.UP, player.yaw) * 0.5
		var room := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at + Vector3.UP * 0.6 + side * 1.3, 1, [player.get_rid()])
		if not get_world_3d().direct_space_state.intersect_ray(room).is_empty():
			side = -side
		at += side
		if absf(at.x) < 1.6 and at.z < 3.4:
			at = Vector3(-1.9, at.y, 3.6)
		at.x = minf(at.x, 4.3)
		global_transform = Transform3D(Basis(Vector3.UP, player.yaw), Vector3(at.x, global_position.y, at.z))
	_bike.show()
	_park()


func capture() -> Variant:
	return [position.x, position.z, rotation.y]


func restore(state: Variant) -> void:
	var place: Array = state
	if place.size() == 3:
		position = Vector3(float(place[0]), position.y, float(place[1]))
		rotation.y = float(place[2])


func _exit_tree() -> void:
	if is_instance_valid(roll):
		roll.ended.disconnect(_got_off)
		roll.end()
