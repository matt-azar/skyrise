extends Prop
## A sound that never stops, placed where it should come from. It has no body.
##
## Good ones: loop_aquarium_filter, loop_aquarium_bubbles, loop_aquarium_drips,
## loop_aquarium_deep, loop_aquarium_lap.

@export var sound_id := "loop_aquarium_filter"
@export var volume := -12.0
@export var reach := 10.0
@export var pitch := 1.0

var _speaker: AudioStreamPlayer3D


func _ready() -> void:
	collision_layer = 0
	_speaker = loop(sound_id, Vector3.ZERO, volume, reach)
	_speaker.unit_size = maxf(reach * 0.25, 1.0)
	_speaker.pitch_scale = pitch
	# Two of the same should not run in step.
	_speaker.play(fposmod(global_position.x * 1.7 + global_position.z * 2.3, _speaker.stream.get_length()))
