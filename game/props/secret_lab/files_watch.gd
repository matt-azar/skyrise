extends Prop
## The watch that stopped at four o'clock, when he put his hand on the Article.

var _watch: Node3D
var _winds := 0


func _ready() -> void:
	ready.connect(LabFilesKit.letters.bind(self), CONNECT_ONE_SHOT)
	_watch = pivot(Vector3(0, 0.1, 0.0))
	_watch.rotation.x = deg_to_rad(-20.0)
	var gold := "#c09a4a r0.25 m0.9"
	var art := LabFilesArt.new()
	art.lathe([Vector2(0.0, -0.01), Vector2(0.044, -0.008), Vector2(0.052, 0.0), Vector2(0.05, 0.008), Vector2(0.045, 0.01), Vector2(0.044, 0.006), Vector2(0.0, 0.006)], Vector3.ZERO, gold, Vector3(90, 0, 0), 32)
	art.cylinder(0.044, 0.0006, Vector3(0, 0, 0.0065), "#efe8d4 r0.6", Vector3(90, 0, 0), 32)
	art.cylinder(0.007, 0.014, Vector3(0, 0.058, 0), gold, Vector3.ZERO, 12)
	art.lathe([Vector2(0.011, -0.0018), Vector2(0.015, -0.0018), Vector2(0.015, 0.0018), Vector2(0.011, 0.0018)], Vector3(0, 0.076, 0), gold, Vector3(90, 0, 0), 18)
	for i: int in 60:
		var a := TAU * i / 60
		art.box(Vector3(0.0009 if i % 5 else 0.0016, 0.0028, 0.0003), Vector3(sin(a) * 0.041, cos(a) * 0.041, 0.007), "#26241f r0.6", Vector3(0, 0, -6.0 * i))
	for i: int in 12:
		var a := TAU * (i + 1) / 12
		art.text(str(i + 1), 0.0115, Vector3(sin(a) * 0.0325, cos(a) * 0.0325, 0.0074), "#26241f r0.6", "sign")
	# Four o'clock
	art.prism(PackedVector2Array([Vector2(-0.0016, -0.004), Vector2(0.0016, -0.004), Vector2(0.0006, 0.022), Vector2(-0.0006, 0.022)]), 0.0006, Vector3(0, 0, 0.0082), "#1c2a4a r0.3 m0.4", Vector3(0, 0, -120))
	art.prism(PackedVector2Array([Vector2(-0.0013, -0.006), Vector2(0.0013, -0.006), Vector2(0.0005, 0.036), Vector2(-0.0005, 0.036)]), 0.0006, Vector3(0, 0, 0.0092), "#1c2a4a r0.3 m0.4")
	art.cylinder(0.0025, 0.004, Vector3(0, 0, 0.009), gold, Vector3(90, 0, 0), 10)
	part(art.build(), Vector3.ZERO, _watch)
	var stand := LabFilesArt.new() # It hangs from a hook
	stand.tube([Vector3(0, 0.02, -0.055), Vector3(0, 0.17, -0.06), Vector3(0, 0.188, -0.045), Vector3(0, 0.18, -0.024)], 0.003, "#b08d4a r0.3 m0.85", 6)
	stand.tube([Vector3(-0.004, 0.172, -0.03), Vector3(-0.03, 0.13, 0.03), Vector3(-0.05, 0.03, 0.03), Vector3(-0.01, 0.026, 0.055), Vector3(0.05, 0.026, 0.04)], 0.0016, gold, 4)
	part(stand.build(), Vector3.ZERO)
	handle("Wind the watch", Vector3(0.14, 0.2, 0.12), Vector3(0, 0.1, 0), func(_player: Player) -> void:
		_winds += 1
		sound("lab_files_wind", Vector3(0, 0.1, 0), -14.0, 1.7)
		var tween := create_tween()
		for i: int in 4:
			tween.tween_property(_watch, "rotation:z", 0.05 if i % 2 else -0.05, 0.08)
		tween.tween_property(_watch, "rotation:z", 0.0, 0.1)
		Captions.say(self, "It will not go. It says four o'clock." if _winds < 4 else "Four o'clock. It has made up its mind.")).name = "Watch"
	Blocks.light_from_probes(self)
