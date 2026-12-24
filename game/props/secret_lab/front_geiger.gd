extends Prop
## A shelf with a Geiger counter to carry about. It counts slowly everywhere, and
## fast near the craft and one thing in the front office.

var _stand: Node3D
var _handle: Interactable


func _ready() -> void:
	_stand = pivot(Vector3(0, 0.0, 0.02))
	_stand.add_child(Counter.new())
	_handle = handle("Take the Geiger counter", Vector3(0.36, 0.26, 0.26), Vector3(0, 0.11, 0.02), func(player: Player) -> void:
		var hands := Hands.of(player)
		if Hands.has(self, "geiger"):
			hands.discard()
			_stand.show()
		elif _stand.visible:
			var held := Held.new(&"geiger", "Geiger counter", Vector3(0.16, 0.16, 0.2))
			held.mass = 1.4
			held.pose = Transform3D(Basis.from_euler(Vector3(0.75, 0.25, 0)), Vector3(0.2, -0.27, -0.42))
			var counter := Counter.new()
			counter.is_live = true
			counter.position.y = 0.0
			held.add_child(counter)
			hands.take(held)
			_stand.hide()
		sound("lab_front_tick", Vector3.ZERO, -8.0, 0.8)
		_look())
	var clock := Timer.new()
	clock.wait_time = 0.5
	clock.autostart = true
	clock.timeout.connect(_look)
	add_child(clock)


func _look() -> void:
	if LabFrontKit.is_near(self, 6.0):
		_handle.prompt = "Put the counter back" if Hands.has(self, "geiger") else ("Take the Geiger counter" if _stand.visible else "Look at the empty shelf")


class Counter extends Node3D:
	const CRAFT := Vector2(-9, -8.6)
	const SCRAP := Vector2(-0.95, 6.5) # The bench with the paperweight.

	var is_live := false
	var is_here := true
	var rate := 0.5

	var _needle: Node3D
	var _lamp: MeshInstance3D
	var _click: AudioStreamPlayer3D
	var _until := 0.5
	var _lit := 0.0

	func _ready() -> void:
		name = "Counter"
		var parts: Array = [[Blocks.rounded_mesh(Vector3(0.12, 0.1, 0.19), 0.012, "#e0b01c r0.5"), LabFrontKit.at(0, 0.05, 0)],
			[Blocks.box_mesh(Vector3(0.122, 0.006, 0.192), "#7f8486 r0.4 m0.8"), LabFrontKit.at(0, 0.062, 0)],
			[Shapes.tube(PackedVector3Array([Vector3(0, 0.1, -0.075), Vector3(0, 0.14, -0.07), Vector3(0, 0.15, -0.04), Vector3(0, 0.15, 0.03), Vector3(0, 0.14, 0.06), Vector3(0, 0.1, 0.066)]), 0.008, Blocks.material("#1a1a1b r0.7"), 8), LabFrontKit.at(-0.035, 0, 0)],
			[Blocks.cylinder_mesh(Vector3(0.03, 0.15, 0.03), "#b9bcbd r0.3 m0.9"), LabFrontKit.at(0.082, 0.05, -0.02, Vector3(PI / 2.0, 0, 0))],
			[Blocks.cylinder_mesh(Vector3(0.018, 0.014, 0.018), "#1a1a1b r0.5"), LabFrontKit.at(0.032, 0.107, 0.066)],
			[Shapes.tube(PackedVector3Array([Vector3(0.082, 0.05, 0.055), Vector3(0.085, 0.06, 0.09), Vector3(0.06, 0.05, 0.105), Vector3(0.03, 0.04, 0.097)]), 0.004, Blocks.material("#1a1a1b r0.8"), 6), Transform3D.IDENTITY]]
		var body := MeshInstance3D.new()
		body.mesh = LabFrontKit.join(parts)
		add_child(body)
		var face := MeshInstance3D.new()
		face.mesh = LabFrontKit.picture("geiger", 1.0)
		face.transform = LabFrontKit.at(0.02, 0.1012, 0.0, Vector3(-PI / 2.0, 0, 0))
		add_child(face)
		_needle = Node3D.new()
		_needle.transform = LabFrontKit.at(0.02, 0.102, 0.021, Vector3(-PI / 2.0, 0, 0))
		add_child(_needle)
		var hand := MeshInstance3D.new()
		hand.mesh = Blocks.box_mesh(Vector3(0.0008, 0.034, 0.0006), "#1c1a17 r0.5")
		hand.position.y = 0.016
		var turning := Node3D.new()
		turning.name = "Turn"
		_needle.add_child(turning)
		turning.add_child(hand)
		_lamp = MeshInstance3D.new()
		_lamp.mesh = Shapes.sphere(Vector3.ONE * 0.012, Blocks.material("#4a3412 r0.3"), 10)
		_lamp.position = Vector3(-0.04, 0.102, 0.08)
		add_child(_lamp)
		Blocks.light_from_probes(self)
		_point(0.0)
		set_process(is_live)
		if not is_live:
			return
		_click = AudioStreamPlayer3D.new()
		_click.stream = Sounds.stream("lab_front_count")
		_click.max_polyphony = 4
		_click.volume_db = -16.0
		add_child(_click)
		var lab := SecretLab.of(self)
		if lab != null:
			lab.news.connect(func(what: StringName, about: Dictionary) -> void:
				if what == &"flight":
					is_here = not bool(about.get("away", false)))

	func _process(delta: float) -> void:
		rate = rate_at(Vector2(global_position.x, global_position.z), is_here, SCRAP)
		_point(move_toward(_level(), clampf(log(1.0 + rate) / log(18.0), 0.0, 1.0) + randf_range(-0.02, 0.02), delta * 1.2))
		_lit -= delta
		if _lit <= 0.0 and _lamp.get_surface_override_material(0) != null:
			_lamp.set_surface_override_material(0, null)
		_until -= delta
		if _until <= 0.0:
			_until = maxf(-log(maxf(randf(), 0.001)) / rate, 0.03)
			_lit = 0.05
			_lamp.set_surface_override_material(0, Blocks.material("#ffb347 g2"))
			_click.play()

	## Counts each second at a place on the floor's plan.
	static func rate_at(place: Vector2, craft_is_here: bool, scrap: Vector2) -> float:
		var rate := 0.5
		if craft_is_here:
			rate += 16.0 * exp(-maxf(place.distance_to(CRAFT) - 3.0, 0.0) / 3.2)
		return rate + 9.0 * exp(-place.distance_to(scrap) / 0.9)

	func _level() -> float:
		return (50.0 - rad_to_deg((_needle.get_child(0) as Node3D).rotation.z)) / 100.0

	func _point(part: float) -> void:
		(_needle.get_child(0) as Node3D).rotation.z = deg_to_rad(50.0 - 100.0 * part)
