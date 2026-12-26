class_name D90Book
extends ActivityStation
## The book of Boethius, open on its desk. Reading bends over it where it lies. Both of its
## pages hold the whole song, so there is nothing to turn.

const PAPER := preload("res://game/props/finale/paradiso/d90_page.gdshader")
const SIZE := Vector2(0.69, 0.46) ## Of both pages together.
const RISEN := 0.045 ## How high the pages lie over the desk.


func _init() -> void:
	super()
	event_name = &"item_read"
	prompt = "Read the book"
	hint = "[Esc]  Step away"


## The desk's slope is this node's own: +Z looks out of the pages, and +Y is their top.
func _ready() -> void:
	Blocks.add_shape(self, "Shape", Vector3(SIZE.x, SIZE.y, 0.08), Vector3(0, 0, RISEN))
	view = Marker3D.new()
	add_child(view)


func use(by: Player) -> void:
	var away := maxf(SIZE.y, SIZE.x / 1.6) * 0.53 / tan(deg_to_rad(Settings.field_of_view) / 2.0)
	view.position = Vector3(0, 0, RISEN + away)
	super(by)


func _station_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact"):
		leave()
