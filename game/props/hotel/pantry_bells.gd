extends Prop
## The board of room bells. A flag drops when a room wants something, or when
## something is delivered there. Press a flag to put it back.

@export var story := 24

var dropped: Array[String] = []

var _flags: Dictionary[String, Node3D] = {}


func _ready() -> void:
	remember()
	var numbers: Array[String] = []
	for number: String in Hotel.data().rooms:
		if number.begins_with(str(story)):
			numbers.append(number)
	for i: int in numbers.size():
		var number := numbers[i]
		var at := Vector3((i % 3 - 1) * 0.17, 0.27 - 0.17 * floorf(i / 3.0), 0.03)
		box(Vector3(0.13, 0.13, 0.004), at, "#17130f r0.6")
		var ring := HotelFood.turned(self, [0.055, 0.0, 0.062, 0.0, 0.062, 0.01, 0.055, 0.01], at, "hotel_gold")
		ring.rotation.x = PI / 2.0
		words(number, 0.022, at + Vector3(0, -0.075, 0.004), Color("e9d9a8"), "deco")
		var flag := pivot(at + Vector3(0, 0.045, 0.006))
		box(Vector3(0.05, 0.06, 0.003), Vector3(0, -0.035, 0), "#b8202c r0.5", flag)
		words("!", 0.045, Vector3(0, -0.034, 0.003), Color("f0e0b8"), "deco", flag)
		_flags[number] = flag
		handle("Reset the bell for " + number, Vector3(0.15, 0.16, 0.04), at, func(_player: Player) -> void:
			if number in dropped:
				dropped.erase(number)
				sound("click", at, -8.0)
			else:
				Captions.say(self, "Room %s wants nothing just now." % number)
			_show())
	FloorManager.when_complete(_connect)
	_show()


func _connect() -> void:
	var hotel := Hotel.of(self)
	if hotel == null:
		return
	hotel.news.connect(func(what: StringName, about: Dictionary) -> void:
		if what in [&"ordered", &"wake_up"]:
			call_for(String(about.get("room", ""))))


func call_for(number: String) -> void:
	if _flags.has(number) and not number in dropped:
		dropped.append(number)
		sound("order_bell", Vector3.ZERO, -8.0, 0.8)
		_show()


func capture() -> Variant:
	return dropped


func restore(state: Variant) -> void:
	dropped.assign(state as Array)
	_show()


func _show() -> void:
	for number: String in _flags:
		_flags[number].rotation.x = 0.0 if number in dropped else -1.5
