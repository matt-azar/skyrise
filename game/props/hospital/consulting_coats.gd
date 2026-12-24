extends HospitalConsultingProp
## The doctor's coat and hat on their stand. His pockets are a fair account of him.

const POCKETS: Array[String] = [
	"A magnifying glass, to look for his glasses.", "Two tickets to a concert in 1949. He was called away.", "A note in his own hand. It may say “bread.”",
	"Four peppermints, for Miss Moss.", "A map of the hospital, drawn from memory. It has one room too many.", "Nothing. Then, on second thought, a button.",
]

var _next := 0


func _ready() -> void:
	handle("Look in the pockets", Vector3(0.42, 0.6, 0.2), Vector3(0, 1.05, 0.24), func(_player: Player) -> void:
		sound("rustle", Vector3(0, 1.0, 0.2), -10.0, 1.1)
		Captions.say(self, POCKETS[_next % POCKETS.size()])
		_next += 1)
	Hospital.listen_to(self, "loop_hospital_consulting_heard_books", "Something in the lining, folded twice.")
