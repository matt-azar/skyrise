extends Prop
## Furniture and litter that need not be drawn from the far side of the pier.

const REACH := 19.0


func _ready() -> void:
	PierStoryModels.fade(self, REACH)
