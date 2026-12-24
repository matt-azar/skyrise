class_name RestSalonCat
extends Prop
## M. Quatorze: a tall wooden cat with a napkin round its neck, who is the fourteenth
## guest when thirteen sit down. The player can carry it to the table. It moves, and
## eats, only while nobody looks.

const TICK := 5.0
const NEAR := 16.0
const LEAVE := 3 # Ticks between one spot and the next.
const WOOD := "#17120f r0.22"
const NAPKIN := "#efe9da r0.8"
## Where it is found when nobody has seated it, from the corner it belongs in, and the
## way it faces, in degrees.
const SPOTS: Array[Array] = [
	[Vector3(0, 0.16, 0), -40.0], [Vector3(0.1, 0, 2.85), -90.0], [Vector3(-6.75, 0, 4.4), 140.0],
	[Vector3(-1.75, 0, 9.55), -120.0], # In the garden, by the fish.
]

## "spot", "table" or "held".
var place := "spot"
var spot := 0

var _body: Node3D
var _head: Node3D
var _bib: Node3D
var _shape: CollisionShape3D
var _touch: Interactable
var _held: Held
var _ticks := 0
var _seat: RestSalonFourteenth


func _ready() -> void:
	remember()
	_body = pivot(Vector3.ZERO)
	var parts := draw(_body)
	_head = parts[0]
	_bib = parts[1]
	Blocks.add_shape(self, "CatShape", Vector3(0.24, 0.66, 0.26), Vector3(0, 0.33, 0))
	_shape = get_node(^"CatShape") as CollisionShape3D
	_touch = handle("Carry M. Quatorze", Vector3(0.28, 0.5, 0.28), Vector3(0, 0.46, 0.02), take, _body)
	Blocks.light_from_probes(self)
	var timer := Timer.new()
	timer.wait_time = TICK
	timer.autostart = true
	timer.timeout.connect(_tick)
	add_child(timer)
	FloorManager.when_complete(func() -> void:
		_seat = get_parent().get_node_or_null(^"SalonFourteenth") as RestSalonFourteenth
		if _seat != null:
			_seat.cat = self
		_put())
	_put()


## The cat, facing +Z, 0.72 tall. Returns its head and its napkin, which turn.
static func draw(root: Node3D) -> Array[Node3D]:
	var body := Node3D.new()
	root.add_child(body)
	_part(body, Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.115, 0), Vector2(0.128, 0.02), Vector2(0.13, 0.09), Vector2(0.115, 0.19), Vector2(0.09, 0.3), Vector2(0.072, 0.4), Vector2(0.056, 0.47), Vector2(0.046, 0.52), Vector2(0, 0.53)]), Blocks.material(WOOD), 28, Vector2(0.92, 1.0)), Vector3(0, 0.02, -0.01))
	_part(body, Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.145, 0), Vector2(0.15, 0.008), Vector2(0.142, 0.024), Vector2(0, 0.026)]), Blocks.material("#b08a45 r0.34 m0.85"), 28), Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		_part(body, Shapes.tube(PackedVector3Array([Vector3(side * 0.045, 0.4, 0.045), Vector3(side * 0.047, 0.3, 0.085), Vector3(side * 0.045, 0.16, 0.108), Vector3(side * 0.044, 0.05, 0.112)]), 0.024, Blocks.material(WOOD), 10), Vector3.ZERO)
		_part(body, Shapes.sphere(Vector3(0.058, 0.04, 0.085), Blocks.material(WOOD), 14), Vector3(side * 0.044, 0.04, 0.128))
		_part(body, Shapes.sphere(Vector3(0.1, 0.17, 0.18), Blocks.material(WOOD), 16), Vector3(side * 0.082, 0.1, -0.015))
	var tail := PackedVector3Array()
	for i: int in 15:
		var turn := lerpf(-2.7, 0.75, i / 14.0)
		tail.append(Vector3(sin(turn) * 0.15, 0.042 + 0.006 * sin(i * 0.8), cos(turn) * 0.15))
	_part(body, Shapes.tube(tail, 0.017, Blocks.material(WOOD), 8), Vector3.ZERO)
	GreenhouseParts.join(body, "rest_salon_cat_body")
	var head := Node3D.new()
	head.position = Vector3(0, 0.575, 0.008)
	root.add_child(head)
	_part(head, Shapes.sphere(Vector3(0.158, 0.132, 0.14), Blocks.material(WOOD), 24), Vector3.ZERO)
	_part(head, Shapes.sphere(Vector3(0.07, 0.048, 0.05), Blocks.material(WOOD), 16), Vector3(0, -0.024, 0.06))
	_part(head, Shapes.sphere(Vector3(0.018, 0.012, 0.012), Blocks.material("#b08a45 r0.34 m0.85"), 10), Vector3(0, -0.008, 0.084))
	for side: float in [-1.0, 1.0]:
		var ear := _part(head, Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.026, 0.03), Vector2(0.002, 0.082), Vector2(0, 0.083)]), Blocks.material(WOOD), 14, Vector2(1.0, 0.5)), Vector3(side * 0.05, 0.036, 0))
		ear.rotation = Vector3(0.06, side * 0.35, -side * 0.24)
		var eye := _part(head, Shapes.sphere(Vector3(0.036, 0.021, 0.014), Blocks.material("#9fc27a r0.08 g0.25"), 16), Vector3(side * 0.034, 0.014, 0.0585))
		eye.rotation = Vector3(-0.1, side * 0.42, side * 0.3)
		var slit := _part(head, Shapes.sphere(Vector3(0.0045, 0.019, 0.006), Blocks.material("#070606 r0.2"), 8), Vector3(side * 0.0355, 0.0142, 0.0645))
		slit.rotation.y = side * 0.42
		for i: int in 3: # Brass whiskers.
			_part(head, Shapes.tube(PackedVector3Array([Vector3(side * 0.024, -0.022 - i * 0.006, 0.076), Vector3(side * 0.07, -0.014 - i * 0.012, 0.078), Vector3(side * 0.105, -0.018 - i * 0.019, 0.066)]), 0.0009, Blocks.material("#b08a45 r0.34 m0.85"), 4), Vector3.ZERO)
	GreenhouseParts.join(head, "rest_salon_cat_head")
	var bib := Node3D.new()
	bib.position = Vector3(0, 0.485, 0.0)
	root.add_child(bib)
	_part(bib, Shapes.lathe(PackedVector2Array([Vector2(0.05, -0.014), Vector2(0.066, -0.012), Vector2(0.068, 0.004), Vector2(0.056, 0.016), Vector2(0.046, 0.012)]), Blocks.material(NAPKIN), 22), Vector3.ZERO)
	var cloth := _part(bib, Shapes.prism(PackedVector2Array([Vector2(-0.062, 0), Vector2(0.062, 0), Vector2(0.05, -0.05), Vector2(0.006, -0.17), Vector2(-0.006, -0.17), Vector2(-0.05, -0.05)]), 0.005, Blocks.material(NAPKIN)), Vector3(0, 0.0, 0.064))
	cloth.rotation.x = -0.32
	for side: float in [-1.0, 1.0]: # The knot, behind.
		var end := _part(bib, Shapes.prism(PackedVector2Array([Vector2(0, -0.01), Vector2(0.085, 0.022), Vector2(0.078, -0.03), Vector2(0, 0.01)]), 0.006, Blocks.material(NAPKIN)), Vector3(0, 0.005, -0.066))
		end.rotation = Vector3(0, PI if side < 0.0 else 0.0, side * 0.35)
	GreenhouseParts.join(bib, "rest_salon_cat_bib")
	return [head, bib]


static func _part(root: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	root.add_child(node)
	return node


func take(player: Player) -> void:
	_held = Held.new(&"salon_cat", "M. Quatorze", Vector3(0.26, 0.7, 0.26))
	draw(_held)
	_held.mass = 6.0
	_held.pose = Transform3D(Basis(Vector3.UP, -0.55), Vector3(0.24, -0.66, -0.72))
	place = "held"
	sound("restaurant_salon_cat", _body.position, -16.0, 1.4)
	Hands.of(player).take(_held)
	_put()
	if _seat != null:
		_seat.show_guest()


## Takes the cat out of the player's hands and seats it at the fourteenth place.
func seat(player: Player) -> void:
	Hands.of(player).discard()
	_held = null
	place = "table"
	_ticks = 0
	_put()


func is_at_table() -> bool:
	return place == "table"


func _put() -> void:
	var here := place != "held"
	_body.visible = here
	_shape.disabled = not here
	_touch.collision_layer = Interactable.LAYER if here else 0
	if place == "table" and _seat != null:
		_body.global_transform = _seat.guest()
	elif place != "held":
		_body.position = SPOTS[spot][0]
		_body.rotation = Vector3(0, deg_to_rad(SPOTS[spot][1]), 0)
	_shape.position = _body.position + Vector3.UP * 0.33
	_touch.prompt = "Carry M. Quatorze" if place != "table" else "Take M. Quatorze from the table"


func _tick() -> void:
	var restaurant := Personne.of(self)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if restaurant == null or player == null:
		return
	if place == "held":
		_come_back(restaurant)
		return
	var from := _body.global_position + Vector3.UP * 0.5
	if player.global_position.distance_to(from) > NEAR or restaurant.is_watched(from):
		return
	_look_at_player(player)
	_ticks += 1
	if place == "table":
		if _seat != null and _seat.bite():
			_bib.rotation.z = randf_range(-0.4, 0.4)
	elif _ticks % LEAVE == 0:
		var next := (spot + 1 + randi() % (SPOTS.size() - 1)) % SPOTS.size()
		var there := to_global(SPOTS[next][0])
		if not restaurant.is_watched(there + Vector3.UP * 0.5) and player.global_position.distance_to(there) > 1.6:
			spot = next
			_put()
			_look_at_player(player)


## Its head follows whoever is in the room, never quite far enough to be sure.
func _look_at_player(player: Player) -> void:
	var way := _body.to_local(player.global_position)
	_head.rotation.y = clampf(atan2(way.x, way.z), -1.15, 1.15)
	_head.rotation.z = randf_range(-0.09, 0.09)


## Put down anywhere else, it finds its own way home.
func _come_back(restaurant: Personne) -> void:
	if is_instance_valid(_held):
		if not _held.get_parent() is Hands.Dropped:
			return # Still in the player's arms.
		if restaurant.is_watched(_held.global_position + Vector3.UP * 0.4) or restaurant.is_watched(to_global(Vector3(0, 0.6, 0))):
			return
		_held.get_parent().queue_free()
	_held = null
	place = "spot"
	spot = 0
	_put()


func capture() -> Variant:
	return {"place": place, "spot": spot}


func restore(state: Variant) -> void:
	var kept: Dictionary = state
	spot = clampi(int(kept.get("spot", 0)), 0, SPOTS.size() - 1)
	place = String(kept.get("place", "spot"))
	if place == "held": # Whatever it was carried to, it went home.
		place = "spot"
		spot = 0
	_put()
	if _seat != null:
		_seat.show_guest()
