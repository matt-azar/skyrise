class_name CasinoShowTap
extends Prop
## A practice board with a pair of gold shoes on it. Set going, they tap a routine by themselves.

## Which foot, and how many sixteenths to the next step.
const STEPS: Array[Vector2i] = [
	Vector2i(0, 2), Vector2i(1, 2), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 4),
	Vector2i(1, 2), Vector2i(0, 2), Vector2i(1, 1), Vector2i(0, 1), Vector2i(1, 2), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 4), Vector2i(1, 4), Vector2i(0, 4)]

var _feet: Array[MeshInstance3D] = []
var _busy := false


func _ready() -> void:
	for i: int in 2:
		_feet.append(part(CasinoShowLook.shoe_mesh(), Vector3(-0.08 + i * 0.16, 0.056, 0.05)))
	handle("Ask for a routine", Vector3(0.5, 0.3, 0.45), Vector3(0, 0.16, 0.05), func(_player: Player) -> void: dance())


func dance() -> void:
	if _busy:
		return
	_busy = true
	for i: int in STEPS.size():
		var foot := _feet[STEPS[i].x]
		var side := -0.08 + STEPS[i].x * 0.16
		var to := Vector3(side + sin(i * 0.9) * 0.18, 0.056, 0.05 + cos(i * 1.3) * 0.12)
		if i == STEPS.size() - 1:
			to = Vector3(side, 0.056, 0.05)
		var tween := create_tween()
		tween.tween_property(foot, "position", foot.position.lerp(to, 0.5) + Vector3(0, 0.07, 0), 0.05)
		tween.tween_property(foot, "position", to, 0.04)
		sound("bowling_music_rim", to, -6.0 - (i % 3) * 2.0, randf_range(1.25, 1.4) if STEPS[i].x == 0 else randf_range(1.05, 1.15))
		await get_tree().create_timer(STEPS[i].y * 0.095, false).timeout
	_feet[1].position = Vector3(0.08, 0.056, 0.05)
	Captions.say(self, ["They'd like you to clap.", "Twenty-one steps. They always do twenty-one.", "Somebody taught them that."].pick_random(), 2.5)
	_busy = false
