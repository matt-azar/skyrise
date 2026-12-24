extends Prop
## Hot dogs on their rollers, going round. One taken is replaced while nobody
## is looking.

var _bars: Array[Node3D] = []
var _dogs: Array[Node3D] = []


func _ready() -> void:
	for i: int in 9:
		var bar := pivot(Vector3(0, 0.2, -0.16 + i * 0.04))
		cylinder(0.014, 0.56, Vector3.ZERO, "#c8cccc r0.25 m1", bar).rotation.z = PI / 2.0
		box(Vector3(0.5, 0.0285, 0.003), Vector3.ZERO, "#a8acac r0.35 m1", bar)
		_bars.append(bar)
	for i: int in 6:
		var dog := pivot(Vector3(-0.12 + 0.24 * (i % 2), 0.223, -0.14 + (i / 2) * 0.12))
		part(Shapes.sphere(Vector3(0.18, 0.028, 0.028), Blocks.material("#a04a2c r0.3"), 12), Vector3.ZERO, dog)
		box(Vector3(0.12, 0.004, 0.002), Vector3(0, 0.0125, 0), "#5c2414 r0.5", dog)
		_dogs.append(dog)
	lamp(Vector3(0, 0.55, 0.1), Color("ffb060"), 0.5, 1.4)
	handle("Take a hot dog", Vector3(0.6, 0.3, 0.44), Vector3(0, 0.25, 0), _take)


func _take(player: Player) -> void:
	for dog: Node3D in _dogs:
		if dog.visible:
			dog.hide()
			sound("reststop_tongs", Vector3(0, 0.25, 0), -10.0)
			Hands.of(player).take(RestStopThings.make("dog"))
			return
	Captions.say(self, "None left. Somebody will see to it.")


func _process(delta: float) -> void:
	for bar: Node3D in _bars:
		bar.rotation.x += delta * 1.1
	var camera := get_viewport().get_camera_3d()
	var seen := camera != null and camera.global_position.distance_to(global_position) < 7.0
	for dog: Node3D in _dogs:
		dog.rotation.x -= delta * 1.1
		if not dog.visible and not seen:
			dog.show()
