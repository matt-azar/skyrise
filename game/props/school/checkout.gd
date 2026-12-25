extends Prop
## The date stamp on the library desk. Give it a book.

const PAD := Vector3(0.0, 0.0, 0.0)

var _stamp: Node3D
var _handle: Interactable


func _ready() -> void:
	_stamp = pivot(Vector3(0.12, 0.02, 0))
	part(SchoolKit.shape("machines/machines", "Stamp"), Vector3.ZERO, _stamp)
	part(SchoolKit.shape("machines/machines", "Pad"), Vector3(0.12, 0, 0))
	part(SchoolKit.picture("sign_due", Vector2(0.14, 0.14)), Vector3(-0.12, 0.002, 0)).rotation.x = -PI / 2.0
	_handle = handle("Stamp the date", Vector3(0.44, 0.16, 0.2), Vector3(0, 0.08, 0), func(_player: Player) -> void: stamp())


func stamp() -> void:
	var held := Hands.carried(self)
	var press := create_tween()
	press.tween_property(_stamp, "position", Vector3(-0.1, 0.06, 0), 0.16)
	press.tween_property(_stamp, "position:y", 0.004, 0.06)
	press.tween_callback(func() -> void: sound("school_stamp", Vector3.ZERO, -5.0))
	press.tween_interval(0.12)
	press.tween_property(_stamp, "position", Vector3(0.12, 0.02, 0), 0.25)
	if held == null or held.id != &"school_book":
		Captions.say(self, "The stamp is set to June 19.")
		return
	fact("school_book")
	held.verb = "Read the card"
	held.on_use = func(by: Player) -> void:
		Captions.say(by, "Due June 19. Borrowed by Wendell, Nell and Ivy.", 5.0)
	Hands.of(SchoolKit.player(self)).describe()
	Captions.say(self, "Due June 19.")
