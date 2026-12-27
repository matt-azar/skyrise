class_name RestSalonCat
extends Prop
## M. Quatorze: a tall wooden cat with a napkin round its neck, who is the fourteenth
## guest when thirteen sit down, as hotels really did. The player can carry it to the
## table. Left anywhere else, it is put back in its corner while nobody looks.

const TICK := 5.0
const MODEL := "res://art/models/evening_things/evening_things.glb" # From tools/assets/evening_things.py.
const HOME := Vector3(0, 0.16, 0) # On its stand in the corner.
const FACING := -40.0 # Degrees.

## "spot", "table" or "held".
var place := "spot"

var _body: Node3D
var _shape: CollisionShape3D
var _touch: Interactable
var _held: Held
var _seat: RestSalonFourteenth


func _ready() -> void:
	remember()
	_body = pivot(Vector3.ZERO)
	draw(_body)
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


## The cat, facing +Z, 0.7 tall.
static func draw(root: Node3D) -> void:
	MadeModel.add(root, MODEL, "tall_cat")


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
		_body.position = HOME
		_body.rotation = Vector3(0, deg_to_rad(FACING), 0)
	_shape.position = _body.position + Vector3.UP * 0.33
	_touch.prompt = "Carry M. Quatorze" if place != "table" else "Take M. Quatorze from the table"


func _tick() -> void:
	var restaurant := Personne.of(self)
	if restaurant != null and place == "held":
		_come_back(restaurant)


## Put down anywhere else, it is carried back to its corner.
func _come_back(restaurant: Personne) -> void:
	if is_instance_valid(_held):
		if not _held.get_parent() is Hands.Dropped:
			return # Still in the player's arms.
		if restaurant.is_watched(_held.global_position + Vector3.UP * 0.4) or restaurant.is_watched(to_global(Vector3(0, 0.6, 0))):
			return
		_held.get_parent().queue_free()
	_held = null
	place = "spot"
	_put()


func capture() -> Variant:
	return {"place": place}


func restore(state: Variant) -> void:
	var kept: Dictionary = state
	place = String(kept.get("place", "spot"))
	if place == "held": # Whatever it was carried to, it went home.
		place = "spot"
	_put()
	if _seat != null:
		_seat.show_guest()
