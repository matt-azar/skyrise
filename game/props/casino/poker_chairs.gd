class_name CasinoPokerChairs
## Who used to sit in the card room's chairs. Nobody does now, but the chairs still play
## the way they did, and each has a habit that gives it away.
##
## "gives" is the mood that shows (see CasinoPokerMind), "charm" the thing in front of the
## chair that shows it, and "habit" the words for it.

const HONEST := 0.85 ## How often a habit shows when it should.
const FALSE_ALARM := 0.05

const FEATURE: Array[Dictionary] = [
	{"name": "DUTCH", "charm": "rye", "gives": "bluff", "habit": "ice", "tight": -0.1, "push": 0.8, "bluff": 0.34, "nerve": 0.6},
	{"name": "MRS. CRANE", "charm": "lamp", "gives": "strong", "habit": "lamp", "tight": 0.32, "push": 0.4, "bluff": 0.04, "nerve": 0.35},
	{"name": "TULLY", "charm": "cigar", "gives": "hoping", "habit": "cigar", "tight": 0.0, "push": 0.55, "bluff": 0.18, "nerve": 0.7},
	{"name": "PROFESSOR", "charm": "book", "gives": "bluff", "habit": "chair", "tight": 0.14, "push": 0.65, "bluff": 0.16, "nerve": 0.45},
	{"name": "SUNDAY", "charm": "dollar", "gives": "strong", "habit": "dollar", "tight": -0.16, "push": 0.3, "bluff": 0.08, "nerve": 0.85},
]
const PARLOR: Array[Dictionary] = [
	{"name": "BUTTONS", "charm": "soda", "gives": "bluff", "habit": "ice", "tight": -0.15, "push": 0.7, "bluff": 0.35, "nerve": 0.8},
	{"name": "AUNT VESTA", "charm": "foot", "gives": "strong", "habit": "charm", "tight": 0.3, "push": 0.4, "bluff": 0.05, "nerve": 0.4},
	{"name": "CODY", "charm": "hat", "gives": "hoping", "habit": "chair", "tight": -0.05, "push": 0.5, "bluff": 0.12, "nerve": 0.7},
	{"name": "LOU", "charm": "cigar", "gives": "bluff", "habit": "cigar", "tight": 0.1, "push": 0.5, "bluff": 0.22, "nerve": 0.5},
]
## What to say when a habit showed and the cards were turned over.
const LINES: Dictionary[String, String] = {
	"ice": "The ice had moved",
	"lamp": "The lamp had flickered",
	"cigar": "The cigar had glowed",
	"chair": "The chair had creaked",
	"dollar": "The dollar had spun",
	"charm": "The rabbit's foot had turned over",
}
const MOODS: Dictionary[String, String] = {"bluff": "bluffing", "strong": "loaded", "hoping": "one card short"}


## Whether a chair in this mood lets its habit show.
static func shows(chair: Dictionary, mood: String, dice: RandomNumberGenerator) -> bool:
	return dice.randf() < (HONEST if mood == chair.gives else FALSE_ALARM)
