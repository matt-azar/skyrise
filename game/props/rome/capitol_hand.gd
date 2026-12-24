class_name RomeCapitolHand
extends Prop
## A slave's left hand in bronze, which burns "like twenty torches join'd" and is not
## hot. The palm faces +Z.

const TIPS: Array[Vector3] = [Vector3(-0.058, 0.4, 0.0), Vector3(-0.02, 0.43, -0.004), Vector3(0.02, 0.415, -0.004), Vector3(0.058, 0.365, 0.0), Vector3(-0.142, 0.28, 0.03)]

var burning := false
var touched := 0

var _flames: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _touch: Interactable
var _voice: Voice
var _crackle: AudioStreamPlayer3D
var _tween: Tween


func _ready() -> void:
	part(_hand(), Vector3.ZERO)
	for tip: Vector3 in TIPS:
		for k: int in 4: # Twenty torches
			var flame := RomeFlame.add(self, tip + Vector3(0.022 * sin(k * 2.4), -0.05 * k + 0.01, 0.02 * cos(k * 1.9)), 0.3 - 0.045 * k)
			_flames.append(flame)
	_light = lamp(Vector3(0, 0.55, 0.12), Color("ffa552"), 1.1, 4.5)
	_touch = handle("", Vector3(0.4, 0.52, 0.3), Vector3(0, 0.26, 0), _use)
	_voice = Voice.add_to(self, Vector3(0, 0.4, 0.2))
	_crackle = loop("loop_rome_fire", Vector3(0, 0.4, 0), -14.0, 8.0)
	remember()
	_show(burning)


func _use(_player: Player) -> void:
	if not burning:
		sound("rome_light", Vector3(0, 0.4, 0), -4.0)
		_show(true)
		for flame: MeshInstance3D in _flames:
			flame.scale = Vector3.ONE * 0.15
		_light.light_energy = 0.1
		_tween = create_tween().set_parallel()
		_tween.tween_property(_light, ^"light_energy", 1.1, 2.0)
		for i: int in _flames.size():
			_tween.tween_property(_flames[i], ^"scale", Vector3.ONE, 1.2 + (i % 4) * 0.3).set_trans(Tween.TRANS_BACK)
		return
	touched += 1
	if touched % 2 == 1:
		if RomeCapitol.seen(self).has("hand"):
			Captions.say(self, "You hold it. It is not warm at all, and neither are you.", 4.0)
		RomeCapitol.saw(self, "hand", _voice if not RomeCapitol.seen(self).has("hand") else null)
		_touch.prompt = "Let go, and put it out"
	else:
		sound("rome_snuff", Vector3(0, 0.4, 0), -4.0)
		_show(false)


func _show(now: bool) -> void:
	burning = now
	if _tween != null:
		_tween.kill()
	for flame: MeshInstance3D in _flames:
		flame.visible = now
		flame.scale = Vector3.ONE
	_light.visible = now
	_light.light_energy = 1.1
	if now and not _crackle.playing:
		_crackle.play()
	elif not now:
		_crackle.stop()
	_touch.prompt = "Light the hand" if not now else ("Take the burning hand" if touched % 2 == 0 else "Let go, and put it out")


func capture() -> Dictionary:
	return {"burning": burning, "touched": touched}


func restore(state: Dictionary) -> void:
	touched = int(state.get("touched", 0))
	_show(bool(state.get("burning", false)))


func _hand() -> Mesh:
	var bronze := Blocks.material(RomeCapitol.BRONZE)
	var parts: Array = []
	var limb := func(path: PackedVector3Array, thick: float) -> void:
		parts.append([Shapes.tube(path, thick, bronze, 12), Transform3D.IDENTITY])
		for joint: Vector3 in path:
			parts.append([Shapes.sphere(Vector3.ONE * thick * 2.06, bronze, 12), Transform3D(Basis.IDENTITY, joint)])
	parts.append([Shapes.lathe(PackedVector2Array([Vector2(0.075, 0), Vector2(0.08, 0.02), Vector2(0.06, 0.03), Vector2(0.05, 0.05), Vector2(0.043, 0.11), Vector2(0.052, 0.17)]), bronze, 20, Vector2(1, 0.72)), Transform3D.IDENTITY])
	parts.append([Shapes.sphere(Vector3(0.165, 0.19, 0.066), bronze, 20), Transform3D(Basis.IDENTITY, Vector3(0.002, 0.2, 0))])
	parts.append([Blocks.rounded_mesh(Vector3(0.148, 0.12, 0.05), 0.024, RomeCapitol.BRONZE), Transform3D(Basis.IDENTITY, Vector3(0.002, 0.22, -0.002))])
	parts.append([Shapes.sphere(Vector3(0.07, 0.11, 0.05), bronze, 14), Transform3D(Basis(Vector3.BACK, 0.4), Vector3(-0.045, 0.175, 0.02))])
	for i: int in 4:
		var foot := Vector3(-0.056 + i * 0.038, 0.265 - 0.006 * absf(i - 1.0), 0)
		var tip := TIPS[i] - Vector3(0, 0.012, 0)
		var curl := Vector3(0, 0, 0.012 + 0.004 * i)
		limb.call(PackedVector3Array([foot, foot.lerp(tip, 0.42) - curl * 0.3, foot.lerp(tip, 0.74), tip + curl]), 0.0165 if i < 3 else 0.0145)
	limb.call(PackedVector3Array([Vector3(-0.058, 0.17, 0.015), Vector3(-0.098, 0.215, 0.028), Vector3(-0.13, 0.25, 0.033), TIPS[4] - Vector3(0, 0.012, 0)]), 0.0175)
	return RomeCapitol.joined(parts)
