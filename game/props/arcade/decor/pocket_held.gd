class_name PocketHeld
extends Held
## The Halfmoon Pocket in the hand. F lifts it to the eyes and plays it.
##
## Hands hide while a station is in use, and this must not. So its body hangs
## from a plain node, and is moved to where the hand is every frame.

const SIZE := Vector3(0.086, 0.148, 0.03)
const SCREEN := Vector3(0, 0.099, 0.0163)
const PICTURE := Vector2(0.0525, 0.07)
const LIFT := Vector3(0, -0.09, -0.36) # From the eyes, while playing.
const LIFT_SECONDS := 0.25

var screen: PocketScreen

var _body: Node3D
var _lift := 0.0
var _up := Transform3D.IDENTITY # Where it is played.


func _init() -> void:
	super(&"halfmoon_pocket", "Halfmoon Pocket", SIZE)
	verb = "Play Night Watch"
	on_use = _play
	pose = Transform3D(Basis.from_euler(Vector3(deg_to_rad(-16), deg_to_rad(-12), deg_to_rad(4))), Vector3(0.15, -0.25, -0.42))
	var loose := Node.new()
	loose.name = "Loose"
	add_child(loose)
	_body = Node3D.new()
	_body.name = "Body"
	loose.add_child(_body)
	var kit := ModelKit.new()
	build(kit)
	kit.finish(_body)
	screen = PocketScreen.new()
	screen.name = "Screen"
	screen.machine = "night_watch"
	screen.screen_size = PICTURE
	screen.position = SCREEN
	_body.add_child(screen)
	screen.finished.connect(func() -> void: verb = "Play Night Watch")


func _process(delta: float) -> void:
	var playing := screen.player != null
	_lift = move_toward(_lift, 1.0 if playing else 0.0, delta / LIFT_SECONDS)
	_body.global_transform = global_transform.interpolate_with(_up, smoothstep(0.0, 1.0, _lift))


func _play(player: Player) -> void:
	_up = player.camera.global_transform * Transform3D(Basis.IDENTITY, LIFT)
	_body.global_transform = _up # So the camera knows where to go.
	screen.use(player)


## A slab of cream plastic with a half moon to steer by.
static func build(kit: ModelKit) -> void:
	kit.box(Vector3(0.084, 0.146, 0.022), Vector3(0, 0.074, 0), HomeSystems.CREAM, 0.009)
	kit.box(Vector3(0.0855, 0.02, 0.0235), Vector3(0, 0.0125, 0), HomeSystems.BROWN, 0.008, Vector3.ZERO, ModelKit.Look.GLOSS)
	kit.box(Vector3(0.071, 0.083, 0.004), Vector3(0, SCREEN.y, 0.011), "#2b2622", 0.0018, Vector3.ZERO, ModelKit.Look.GLOSS)
	kit.box(Vector3(PICTURE.x + 0.004, PICTURE.y + 0.004, 0.003), Vector3(0, SCREEN.y, 0.0135), "#0b0e10", 0.001, Vector3.ZERO, ModelKit.Look.GLOSS)
	kit.rod(0.0135, 0.004, Vector3(-0.023, 0.04, 0.0115), "#2b2622", Vector3(90, 0, 0), ModelKit.Look.GLOSS, 0.0125, 20)
	kit.ball(Vector3(0.012, 0.012, 0.006), Vector3(-0.023, 0.04, 0.0135), "#4a433c", Vector3.ZERO, ModelKit.Look.GLOSS, 12)
	for i: int in 2:
		kit.rod(0.006, 0.005, Vector3(0.015 + i * 0.0165, 0.036 + i * 0.007, 0.0125), HomeSystems.ORANGE, Vector3(90, 0, 0), ModelKit.Look.GLOSS, 0.0052, 14)
	for i: int in 5:
		kit.box(Vector3(0.0014, 0.009, 0.001), Vector3(0.012 + i * 0.0042, 0.0125, 0.0119), "#1c120b", 0.0, Vector3(0, 0, -20))
	kit.rod(0.006, 0.004, Vector3(0.0425, 0.115, 0), "#2b2622", Vector3(0, 0, 90))
	kit.ball(Vector3.ONE * 0.0035, Vector3(-0.0315, 0.128, 0.0135), "#ff5a30", Vector3.ZERO, ModelKit.Look.GLOW, 6)
	kit.box(Vector3(0.07, 0.022, 0.006), Vector3(0, 0.128, -0.0095), HomeSystems.BROWN, 0.002) # The cartridge in its back.
