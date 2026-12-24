class_name HauntedShovelRest
extends Prop
## Where a shovel leans. The house never runs out of them, and one can be put back.

@export var wide := false

var _shown: HauntedShovel
var _handle: Interactable


func _ready() -> void:
	_shown = HauntedShovel.new(wide)
	_shown.transform = Transform3D(Basis.from_euler(Vector3(PI / 2.0 + 0.16, 0, 0)), Vector3(0, 0.5, 0.17))
	add_child(_shown)
	_handle = handle("", Vector3(0.3, 1.2, 0.24), Vector3(0, 0.6, 0.12), _on_used)


func _on_used(player: Player) -> void:
	if HauntedShovel.held_by(self) != null:
		Hands.of(player).discard()
		return
	Hands.of(player).take(HauntedShovel.new(wide))


func _process(_delta: float) -> void:
	_handle.prompt = "Lean the shovel here" if HauntedShovel.held_by(self) != null else ("Take the coal shovel" if wide else "Take the sexton's spade")
