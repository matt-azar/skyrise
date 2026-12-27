class_name RomeCapitolHand
extends Prop
## A slave's left hand in bronze, which burns "like twenty torches join'd" and is not
## hot. The palm faces +Z.

const TIPS: Array[Vector3] = [Vector3(-0.082, 0.45, 0.068), Vector3(0.013, 0.47, 0.072), Vector3(0.08, 0.44, 0.062), Vector3(0.125, 0.378, 0.06), Vector3(-0.155, 0.285, 0.098)]

var burning := false
var touched := 0

var _flames: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _touch: Interactable
var _voice: Voice
var _crackle: AudioStreamPlayer3D
var _tween: Tween


func _ready() -> void:
	part(RomeTiringShapes.model("bronze_hand"), Vector3.ZERO)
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
			Captions.say(self, "The flame does not burn your hand.", 4.0)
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
