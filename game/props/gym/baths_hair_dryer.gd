extends Prop
## A hand dryer for hair, in its ring on the counter. Take it, and it blows until it is back.

const COLORS: Array[String] = ["#e4572e", "#f2b632", "#3f8f5f"]

@export var color := 0

var _here: Node3D
var _air: AudioStreamPlayer3D
var _handle: Interactable


func _ready() -> void:
	_here = pivot(Vector3(0, 0.17, 0))
	_here.rotation = Vector3(-0.5, 0.35, 0)
	_shape(_here)
	_air = loop("loop_gym_baths_dryer", Vector3(0, 0.2, 0), -8.0, 10.0)
	_handle = handle("Take the hair dryer", Vector3(0.2, 0.34, 0.24), Vector3(0, 0.17, 0), _use)


func _shape(to: Node3D) -> void:
	var paint := COLORS[color] + " r0.3"
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, -0.075), Vector2(0.03, -0.07), Vector2(0.043, -0.035), Vector2(0.04, 0.02), Vector2(0.026, 0.055), Vector2(0.026, 0.1), Vector2(0.022, 0.1), Vector2(0, 0.06)], Vector3(0, 0.03, 0), paint, Vector3(90, 0, 0), 24)
	made.cylinder(0.0275, 0.025, Vector3(0, 0.03, 0.095), "chrome", Vector3(90, 0, 0))
	made.rounded(Vector3(0.03, 0.12, 0.036), 0.013, Vector3(0, -0.055, -0.025), paint, Vector3(12, 0, 0))
	made.box(Vector3(0.01, 0.024, 0.004), Vector3(0, -0.035, -0.003), GymClub.WHITE, Vector3(12, 0, 0))
	for i: int in 4:
		made.box(Vector3(0.002, 0.04, 0.004), Vector3((i - 1.5) * 0.009, 0.03, -0.044), "#26282a r0.7")
	part(made.build(), Vector3.ZERO, to)


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	if not _here.visible:
		if hands.item != null and hands.item.id == &"gym_dryer" and hands.item.data.home == self:
			hands.discard()
		_back()
		return
	var held := Held.new(&"gym_dryer", "Hair dryer", Vector3(0.1, 0.2, 0.2))
	var turned := pivot(Vector3(0, 0.1, 0), held)
	turned.rotation.y = PI * 0.8
	_shape(turned)
	held.data["home"] = self
	held.verb = "Dry your hair"
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.22, -0.28, -0.42))
	held.on_use = func(by: Player) -> void:
		var lines: Array = GymBaths.data().says.dryer
		held.data["used"] = int(held.data.get("used", -1)) + 1
		var air := AudioStreamPlayer3D.new()
		air.stream = Sounds.stream("loop_gym_baths_dryer")
		air.volume_db = -8.0
		held.add_child(air)
		air.play()
		Captions.say(by, lines[int(held.data.used) % lines.size()])
		await get_tree().create_timer(3.0, false).timeout
		if is_instance_valid(air):
			air.queue_free()
	_here.hide()
	_handle.prompt = "Put the hair dryer back"
	sound("click", Vector3(0, 0.2, 0), -8.0, 1.3)
	hands.take(held)
	held.tree_exiting.connect(func() -> void:
		if held.is_queued_for_deletion():
			_back())


func _back() -> void:
	if not is_inside_tree():
		return
	_here.show()
	_handle.prompt = "Take the hair dryer"
	sound("click", Vector3(0, 0.2, 0), -8.0, 1.0)
