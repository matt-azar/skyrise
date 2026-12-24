extends Prop
## Something on castors: the medicine trolley and the folding screens. A push rolls it
## the way the player looks, until it slows or something is in the way.

const ROOM := Rect2(-19.7, 3.4, 11.4, 11.2) ## It stays on the ward.

@export var title := "the trolley"
@export var size := Vector3(0.74, 0.96, 0.46)
## A bowl of peppermints on top, and medicine glasses that rattle.
@export var mints := false
## The library cart's books, which can be looked into.
@export var books := false

const BOOKS: Array[String] = ["\"The Lighthouse Keeper's Cat.\" Due back Thursday. It does not say which.", "\"Knots, and When to Leave Them.\" A good one for the small hours.",
		"\"A Short History of Soup.\" Four hundred pages.", "\"The Elevator Murders.\" Somebody has penciled, on page one: it was the stairs.", "\"Birds of the Upper Stories.\" The pigeon has eleven pages."]

var _speed := 0.0
var _book := 0
var _way := Vector3.ZERO
var _home := Vector2.ZERO


func _ready() -> void:
	remember()
	_home = Vector2(position.x, position.z)
	handle("Push " + title, size + Vector3(0.05, -0.02, 0.05), Vector3(0, size.y / 2.0, 0), push)
	if mints:
		handle("Take a peppermint", Vector3(0.16, 0.12, 0.16), Vector3(0.24, size.y + 0.05, 0.08), func(player: Player) -> void:
			Sounds.play(player.camera, "pier_food_paper", Vector3(0, -0.1, -0.3), -14.0)
			Captions.say(self, "For staff, says the bowl. It does not say which staff.", 3.0))
	if books:
		handle("Look at a book", Vector3(0.24, 0.16, 0.26), Vector3(-0.2, size.y + 0.07, 0), func(_player: Player) -> void:
			sound("page", Vector3(0, 1, 0), -10.0)
			Captions.say(self, BOOKS[_book % BOOKS.size()], 4.0)
			_book += 1)
	set_physics_process(false)


func capture() -> Variant:
	return [position.x, position.z]


func restore(state: Variant) -> void:
	if state is Array and (state as Array).size() == 2:
		position.x = float(state[0])
		position.z = float(state[1])


func push(player: Player) -> void:
	_way = Vector3(-sin(player.yaw), 0, -cos(player.yaw))
	_speed = 1.35
	sound("hospital_ward_castors", Vector3(0, 0.1, 0), -10.0, randf_range(0.95, 1.05))
	if mints:
		sound("hotel_clink", Vector3(0, size.y, 0), -20.0, 1.3)
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	_speed -= delta * 1.15
	var next := position + _way * _speed * delta
	# Lifted a little, so the floor itself is not in the way.
	var stopped := test_move(global_transform.translated(Vector3.UP * 0.03), _way * (_speed * delta + 0.03))
	if _speed <= 0.0 or stopped or not ROOM.grow(-size.x / 2.0).has_point(Vector2(next.x, next.z)):
		_speed = 0.0
		set_physics_process(false)
		return
	position = next
