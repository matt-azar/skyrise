extends Prop
## Puppets on pegs, waiting. Any of them takes a bow when it is touched. One of them, by
## and by, is found facing the wall.

const S := "rome_tiring_"
const WORDS: Dictionary[String, String] = {
	"caesar": "Caesar. New arms, new legs, the same head. He says it is the same puppet.",
	"brutus": "Brutus. The strings are honorable and the knots are not.",
	"cassius": "Cassius. Lean. Moths.",
	"antony": "Antony. He bows a moment longer than the rest.",
	"portia": "Portia. Mended at the thigh, and she did not say a word.",
	"calpurnia": "Calpurnia. She has been told it was only a dream.",
	"soothsayer": "The Soothsayer. He knew you would do that.",
	"casca": "Casca. His right arm has been replaced nine times.",
	"poet": "Cinna the poet. He comes apart easily, by design.",
	"lucius": "Lucius. Asleep. He bows anyway.",
}

## Which puppets, with commas between, and how far apart.
@export var hung := "caesar,brutus"
@export var apart := 0.23
@export var high := 1.55
@export var turns := false

var _puppets: Array[RomeTiringPuppet] = []
var _turned := -1
var _left := 0.0


func _ready() -> void:
	var names := hung.split(",")
	for i: int in names.size():
		var peg := pivot(Vector3((i - (names.size() - 1) / 2.0) * apart, high - 0.36, 0.1))
		var puppet := RomeTiringPuppet.make(names[i], false)
		puppet.held_pose = "droop"
		puppet.set_pose("droop", true)
		peg.add_child(puppet)
		puppet.face(0.0)
		puppet.advance(0.01)
		_puppets.append(puppet)
		part(RomeTiringShapes.joined([[RomeTiringShapes.rod(0.0015, 0.14, -1.0, 5), Vector3(0, 0.4, 0), "#55524c"], [RomeTiringShapes.rod(0.008, 0.12), RomeTiringShapes.at(0, 0.47, -0.045, Vector3(90, 0, 0)), "#5a3418"]]), Vector3.ZERO, peg)
		handle("Touch %s" % names[i].capitalize() if names[i] != "poet" else "Touch Cinna the poet", Vector3(apart * 0.92, 0.42, 0.18), peg.position + Vector3(0, 0.19, 0.02), func(_player: Player) -> void:
			sound(S + "wood_%d" % randi_range(0, 2), peg.position, -8.0, 1.25)
			puppet.face(0.0)
			puppet.act("bow")
			_left = 4.0
			set_process(true)
			Captions.say(self, WORDS[names[i]])
			if _turned == i:
				_turned = -1
			_turn_one(i))
	set_process(false)


## Later, unseen, another one turns its back.
func _turn_one(not_this: int) -> void:
	var rome := Rome.of(self)
	if not turns or rome == null or _turned >= 0:
		return
	await get_tree().create_timer(12.0, false).timeout
	if not is_inside_tree() or _turned >= 0:
		return
	var which := (not_this + 3) % _puppets.size()
	rome.when_unseen(self, Vector3(0, high, 0.1), func() -> void:
		_turned = which
		_puppets[which].face(PI / 0.62)
		_puppets[which].rotation.y = PI)


func _process(delta: float) -> void:
	_left -= delta
	for puppet: RomeTiringPuppet in _puppets:
		puppet.advance(delta)
	if _left <= 0.0:
		set_process(false)
