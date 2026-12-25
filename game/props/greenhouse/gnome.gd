extends Prop
## The garden gnome. He stands somewhere else on each visit.
##
## Place `spots` copies around the garden, numbered 0, 1, 2... with `spot`. Only
## one of them is there at a time.

@export var spot := 0
@export var spots := 1


## Which spot he stands at on a visit.
static func place_on(visit: int, count: int) -> int:
	return posmod(visit, maxi(count, 1))


func _ready() -> void:
	var garden := Garden.of(self)
	if place_on(garden.visits, spots) != posmod(spot, maxi(spots, 1)):
		visible = false
		process_mode = Node.PROCESS_MODE_DISABLED
		return
	Blocks.add_shape(self, "Shape", Vector3(0.2, 0.55, 0.18), Vector3(0, 0.275, 0))
	handle("Look at the gnome", Vector3(0.3, 0.64, 0.28), Vector3(0, 0.32, 0), func(_player: Player) -> void:
		Captions.say(self, "A clay gnome with a lantern. There is fresh soil on his boots.")
		fact("greenhouse_gnome"))


func is_here() -> bool:
	return visible
