extends Prop
## A barometer. The colonel had the dial painted over. Its needle has been climbing all night.

const WORDS: Array[String] = ["STORM", "RAIN", "CHANGE", "FAIR", "COMPANY"]

var _needle: Node3D


func _ready() -> void:
	ready.connect(LabFilesKit.letters.bind(self), CONNECT_ONE_SHOT)
	var art := LabFilesArt.new()
	art.cylinder(0.092, 0.002, Vector3(0, -0.03, 0.045), "#ece6d4 r0.7", Vector3(90, 0, 0), 32)
	for i: int in 5:
		var a := deg_to_rad(-100.0 + i * 50.0)
		art.text(WORDS[i], 0.0125, Vector3(sin(a) * 0.066, -0.03 + cos(a) * 0.066, 0.0475), "#8a2f26 r0.8" if i == 4 else "#26241f r0.8", "sign", Vector3(0, 0, -rad_to_deg(a)))
	for i: int in 41:
		var a := deg_to_rad(-100.0 + i * 5.0)
		art.box(Vector3(0.001, 0.006, 0.0006), Vector3(sin(a) * 0.084, -0.03 + cos(a) * 0.084, 0.0465), "#26241f r0.8", Vector3(0, 0, -rad_to_deg(a)))
	art.box(Vector3(0.012, 0.16, 0.004), Vector3(0, 0.13, 0.022), "#ece6d4 r0.6")
	art.box(Vector3(0.0035, 0.1, 0.002), Vector3(0, 0.105, 0.025), "#a02c22 r0.3")
	part(art.build(), Vector3.ZERO)
	_needle = pivot(Vector3(0, -0.03, 0.05))
	var hand := LabFilesArt.new()
	hand.prism(PackedVector2Array([Vector2(-0.003, -0.02), Vector2(0.003, -0.02), Vector2(0.0012, 0.058), Vector2(-0.0012, 0.058)]), 0.001, Vector3.ZERO, "#1c1a18 r0.4")
	hand.cylinder(0.005, 0.004, Vector3(0, 0, 0.001), "#b08d4a r0.3 m0.85", Vector3(90, 0, 0), 12)
	part(hand.build(), Vector3.ZERO, _needle)
	handle("Tap the barometer", Vector3(0.24, 0.52, 0.08), Vector3(0, 0, 0.05), func(_player: Player) -> void:
		sound("museum_glass_tap", Vector3(0, 0, 0.05), -8.0)
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(_needle, "rotation:z", _wanted() + 0.35, 0.15)
		tween.tween_property(_needle, "rotation:z", _wanted() - 0.12, 0.3)
		tween.tween_property(_needle, "rotation:z", _wanted(), 0.4)
		Captions.say(self, "Rising. " + ("It says you are company." if _share() >= 1.0 else "Fair, turning to company."))).name = "Dial"
	_settle()
	var lab := SecretLab.of(self)
	if lab != null:
		lab.restored.connect(_settle)
		lab.stamped.connect(func(_id: String) -> void: _settle())


func _share() -> float:
	var lab := SecretLab.of(self)
	return float(lab.stamps().size()) / SecretLab.STAMPS.size() if lab != null else 0.0


func _wanted() -> float:
	return -deg_to_rad(lerpf(48.0, 100.0, _share()))


func _settle() -> void:
	_needle.rotation.z = _wanted()
