class_name HauntedScuttleSpot
extends Prop
## Where the coal scuttles stand. One can be taken and another brought back.

var _shown: HauntedScuttle
var _handle: Interactable


func _ready() -> void:
	_shown = HauntedScuttle.new()
	add_child(_shown)
	_handle = handle("", Vector3(0.36, 0.4, 0.36), Vector3(0, 0.18, 0), func(player: Player) -> void:
		if Hands.has(self, HauntedScuttle.ID):
			Hands.of(player).discard()
		else:
			Hands.of(player).take(HauntedScuttle.new())
		sound("haunted_under_coin", Vector3.ZERO, -14.0, 0.6))


func _process(_delta: float) -> void:
	_handle.prompt = "Set the scuttle down" if Hands.has(self, HauntedScuttle.ID) else "Take a coal scuttle"
