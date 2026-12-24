extends WhiteRoomProp
## Something with little to do but be looked at or touched. In floor data, `set`
## its prompt and its lines, with | between them. With `by_age` there is one line
## for each age, and otherwise they take turns.

@export var prompt := ""
@export var lines := ""
@export var by_age := false
@export var size := Vector3(0.3, 0.3, 0.3)
@export var at := Vector3(0, 0.15, 0)
@export var noise := ""

var _said := 0


func _ready() -> void:
	middle = at
	handle(prompt, size, at, func(_player: Player) -> void:
		var all := lines.split("|")
		var number := room.age if by_age and room != null else _said
		_said += 1
		if not noise.is_empty():
			sound(noise, at, -12.0)
		Captions.say(self, all[number % all.size()]))
	live()
