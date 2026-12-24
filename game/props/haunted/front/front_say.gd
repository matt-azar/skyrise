class_name HauntedFrontSay
extends Prop
## Something small that can be used over and over, with a sound and the next of
## its remarks. The remarks are a list or a key in data/haunted_front.json.

@export var prompt := "Look"
@export var remarks: Variant = []
@export var noise := ""
@export var volume := -8.0
@export var pitch := 1.0
@export var reach_size := Vector3(0.3, 0.3, 0.3)
@export var reach_at := Vector3(0, 0.15, 0)

var used := 0


func _ready() -> void:
	if remarks is String:
		remarks = HauntedFrontKit.data()[remarks]
	handle(prompt, reach_size, reach_at, _use)


func _use(_by: Player) -> void:
	if not noise.is_empty():
		sound(noise, reach_at, volume, pitch)
	Captions.say(self, String((remarks as Array)[used % (remarks as Array).size()]))
	used += 1
