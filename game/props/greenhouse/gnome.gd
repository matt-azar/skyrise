extends Prop
## The gnome. He is never where he was on the last visit, and he turns toward
## the player whenever nobody is looking.
##
## Place `spots` copies around the garden, numbered 0, 1, 2... with `spot`. Only
## one of them is there at a time.

@export var spot := 0
@export var spots := 1

const NEAR := 11.0
const REMARKS: Array[String] = [
	"He says nothing. He was here first.",
	"His lantern is warm.",
	"There is fresh soil on his boots.",
	"He has the look of someone who was just talking.",
	"He would rather not say where he was before.",
	"Up close, he is smiling slightly more.",
]

var _model: Node3D
var _said := 0


## Which spot he stands at on a visit.
static func place_on(visit: int, count: int) -> int:
	return posmod(visit, maxi(count, 1))


func _ready() -> void:
	_model = Ironwork.model_in(self)
	var garden := Garden.of(self)
	if place_on(garden.visits, spots) != posmod(spot, maxi(spots, 1)):
		visible = false
		process_mode = Node.PROCESS_MODE_DISABLED
		return
	_said = garden.visits % REMARKS.size()
	Blocks.add_shape(self, "Shape", Vector3(0.2, 0.55, 0.18), Vector3(0, 0.275, 0))
	handle("Say hello", Vector3(0.3, 0.64, 0.28), Vector3(0, 0.32, 0), func(_player: Player) -> void:
		Captions.say(self, REMARKS[_said % REMARKS.size()])
		_said += 1
		fact("greenhouse_gnome"))
	var watch := Timer.new()
	watch.wait_time = 0.8
	watch.autostart = true
	watch.timeout.connect(_turn_if_unseen)
	add_child(watch)


func is_here() -> bool:
	return visible


func _turn_if_unseen() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var away := camera.global_position - global_position
	if away.length() > NEAR:
		return
	for tall: float in [0.0, 0.3, 0.6]:
		if camera.is_position_in_frustum(global_position + Vector3.UP * tall):
			return
	_model.global_rotation.y = atan2(away.x, away.z)
