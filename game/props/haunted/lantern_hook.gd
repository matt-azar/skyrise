class_name HauntedLanternHook
extends Prop
## A hook where a spirit lantern hangs. There is always one here to take, and
## the one in hand can be hung back.

var _shown: HauntedLantern
var _handle: Interactable


func _ready() -> void:
	_shown = HauntedLantern.new()
	_shown.position = Vector3(0, -0.17, 0.12)
	_shown.scale = Vector3.ONE * 0.95
	add_child(_shown)
	_shown.remove_from_group(HauntedLantern.ID) # Only the one in hand shows spirits.
	_handle = handle("Take the spirit lantern", Vector3(0.24, 0.46, 0.26), Vector3(0, 0, 0.12), _on_used)


## The words depend on what is in hand.
func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and player.target == _handle:
		_handle.prompt = "Hang up the lantern" if Hands.has(self, HauntedLantern.ID) else "Take the spirit lantern"


func _on_used(player: Player) -> void:
	var hands := Hands.of(player)
	if Hands.has(self, HauntedLantern.ID):
		hands.discard()
		sound("haunted_shutter", Vector3.ZERO, -14.0, 0.7)
		_shown.visible = true
		return
	_shown.visible = false # If it was already gone, there is still one here.
	hands.take(HauntedLantern.new())
	Captions.say(self, "F turns the shutter. The green light shows what the dead left behind.")
	fact("haunted_lantern")
