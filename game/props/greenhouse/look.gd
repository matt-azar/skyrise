extends Prop
## Something with nothing to do but look at it, and one or two remarks to make.
## `prompt` and `remarks` replace the usual ones for its kind.

@export var prompt := ""
@export var remarks := PackedStringArray()

## Prompt, remarks, and the size and middle of the space that counts.
const KINDS: Dictionary[String, Array] = {
	"greenhouse_boots": ["Look in the boots", ["Still wet inside.", "Size nine and a half. Whoever it was stood here for some time."], Vector3(0.34, 0.4, 0.3), Vector3(0, 0.2, 0)],
	"greenhouse_compost_bags": ["Read the bag", ["All-purpose compost. The purposes are listed on the back. There are fifty.", "Number thirty-one is \"company\".", "Best before: everything."], Vector3(1.9, 0.72, 1.0), Vector3(0.15, 0.36, 0)],
	"greenhouse_bust": ["Look at the bust", ["Our founder. The nose is a later opinion.", "He has been turned to face the ferns. He asked."], Vector3(0.32, 0.54, 0.34), Vector3(0, 0.27, 0)],
}

var _next := 0


func _ready() -> void:
	var usual: Array = KINDS.get(Ironwork.kind_of(self), ["Look", ["Nothing to add."], Vector3.ONE * 0.4, Vector3(0, 0.2, 0)])
	if remarks.is_empty():
		remarks = PackedStringArray(usual[1] as Array)
	if Ironwork.kind_of(self) == "greenhouse_bust":
		Blocks.add_shape(self, "Shape", Vector3(0.22, 0.5, 0.24), Vector3(0, 0.25, 0))
	handle(prompt if not prompt.is_empty() else String(usual[0]), usual[2], usual[3], func(_player: Player) -> void:
		Captions.say(self, remarks[_next % remarks.size()])
		_next += 1)
