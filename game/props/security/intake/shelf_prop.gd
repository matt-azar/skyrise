extends Prop
## Furniture with things standing or hanging on it that can be taken.

## Named "file/shelf", from data/security.
@export var shelf := ""

var things: SecurityShelf


func _ready() -> void:
	remember()
	things = SecurityShelf.add(self, SecurityThings.file(shelf.get_slice("/", 0)).shelves[shelf.get_slice("/", 1)].things)


func capture() -> Variant:
	return things.here


func restore(state: Variant) -> void:
	things.put_state(state as Array)
