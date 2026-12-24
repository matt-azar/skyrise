class_name RomeHeavensComet
extends Prop
## Caesar's comet, on a peg on its post: tin, gauze and a good deal of string. Hung, it runs
## up its wire to the firmament, and Rome can see it when the weather lets it.

var hung := false

var _tin: Node3D
var _handle: Interactable
var _voice: Voice
var _tween: Tween


func _ready() -> void:
	_tin = pivot(Vector3(0, 1.62, 0.16))
	const TIN := "#c9cdd2 r0.28 m0.85"
	for i: int in 8:
		var angle := TAU * i / 8.0
		var ray := part(Shapes.prism(PackedVector2Array([Vector2(-0.03, 0), Vector2(0.03, 0), Vector2(0.0, 0.15 if i % 2 == 0 else 0.1)]), 0.008, Blocks.material(TIN)), Vector3.ZERO, _tin)
		ray.rotation.z = angle
	ball(0.045, Vector3(0, 0, 0.01), "#ffe9b8 r0.4 g0.9", _tin)
	for i: int in 9: # Its tail, hanging down while nobody needs it.
		var angle := (i - 4) * 0.055
		var strip := box(Vector3(0.028, 0.78 - absf(i - 4) * 0.06, 0.003), Vector3(sin(angle) * 0.42, -0.06 - cos(angle) * 0.36, -0.004 + 0.003 * (i % 3)), "#dfe5ee r0.9 a0.45" if i % 2 == 0 else "#b9cbe6 r0.9 a0.45", _tin)
		strip.rotation.z = angle
	RomeHeavensKit.merge(_tin)
	_handle = handle("", Vector3(0.5, 1.2, 0.36), Vector3(0, 1.35, 0.14), func(_player: Player) -> void: hang(not hung))
	_voice = Voice.add_to(self, Vector3(0, 1.7, 0.2))
	remember()
	_show()


func hang(now: bool) -> void:
	hung = now
	sound("rome_heavens_rope", Vector3(0, 1.8, 0), -6.0)
	var heavens := RomeHeavens.of(self)
	if heavens != null:
		heavens.hang_comet(now)
	if now:
		sound("rome_heavens_comet", Vector3(0, 3, 0), -8.0)
		_voice.speak("rome_heavens/calpurnia_comet")
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tin.show()
	_tween.tween_property(_tin, "position:y", 4.4 if now else 1.62, 2.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_show)


func _show() -> void:
	_tin.visible = not hung
	_tin.position.y = 4.4 if hung else 1.62
	_handle.prompt = "Take Caesar’s comet down" if hung else "Hang Caesar’s comet"


func capture() -> Dictionary:
	return {"hung": hung}


func restore(state: Dictionary) -> void:
	hung = bool(state.get("hung", hung))
	_show()
