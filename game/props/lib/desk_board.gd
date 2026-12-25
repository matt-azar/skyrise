extends Prop
## The notice board's own title. What hangs on it are documents and prints.


func _ready() -> void:
	words("FOR READERS", 0.055, Vector3(0, 1.281, 0.036), Color("d9b566"), "serif_bold").shaded = true
