extends Prop
## Something small that does one thing: makes a sound, moves a little and has its say.

@export var prompt := "Look"
## What is said, one after another, with | between.
@export var lines := ""
@export var noise := ""
@export var pitch := 1.0
@export var size := Vector3(0.2, 0.2, 0.2)
@export var at := Vector3(0, 0.1, 0)
## A shape from RomeTiringTabletop, or nothing.
@export var thing := ""
## How far it tips or lifts when used.
@export var tip := 0.0
@export var lift := 0.0

var used := 0


func _ready() -> void:
	var body := part(RomeTiringTabletop.item(thing), Vector3.ZERO) if not thing.is_empty() else null
	handle(prompt, size, at, func(_player: Player) -> void:
		if not noise.is_empty():
			sound(noise, at, -6.0, pitch * randf_range(0.96, 1.04))
		var said := lines.split("|")
		Captions.say(self, said[used % said.size()])
		used += 1
		if body != null and (tip != 0.0 or lift != 0.0):
			var tween := body.create_tween()
			tween.tween_property(body, "rotation:x", tip, 0.25).set_trans(Tween.TRANS_SINE)
			tween.parallel().tween_property(body, "position:y", lift, 0.25).set_trans(Tween.TRANS_SINE)
			tween.tween_interval(0.35)
			tween.tween_property(body, "rotation:x", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
			tween.parallel().tween_property(body, "position:y", 0.0, 0.35).set_trans(Tween.TRANS_SINE))
