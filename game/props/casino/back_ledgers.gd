extends Prop
## Something on shelves that can be taken down and read a line of, one after another: old
## cage ledgers, or the Eye's cans of film.

const LEDGERS: Array[String] = [
	"\"Counted the vault. Counted it back in again.\"", "\"Man wanted to buy the counter. Gave him a price. He is thinking.\"", "\"One button, taken in as a nickel. Kept it. It's a good button.\"",
	"\"Lena brought down a list of names. I brought up a pie.\"", "\"New bags. The red one is the heavy one.\"", "\"Painted the gold bars again.\"", "\"Asked G.M. when we close. He asked me what I meant.\"",
]

const CANS: Array[String] = [
	"\"Reel 9. Table four, an ordinary night. Nothing happens. Beautifully lit.\"", "\"Reel 12. The Professor's hands, twenty minutes of them.\"", "\"Reel 17. IVY. Watched eleven times. Do not lend out.\"",
	"\"Reel 20. Gus, alone, putting a chip on 35. It wins. He leaves it there.\"", "\"Reel 23. The same as reel 9. Different night.\"", "\"Reel 31. Mostly somebody's hat.\"",
]

@export var cans := false

var _next := 0


func _ready() -> void:
	if cans:
		_build_cans()
	else:
		_build_ledgers()


func _read(_player: Player) -> void:
	var says := CANS if cans else LEDGERS
	sound("film_can" if cans else "page", Vector3(0, 0.2, 0.2), -6.0)
	Captions.say(self, says[_next % says.size()], 5.0)
	_next += 1


## Flat cans on edge and in piles, on the four shelves of the rack in the data.
func _build_cans() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 9
	var art := BowlingAssembly.new()
	for shelf: int in 4:
		var x := -0.7
		while x < 0.62:
			if luck.randf() < 0.35: # A pile
				for i: int in luck.randi_range(2, 6):
					art.cylinder(0.135, 0.028, Vector3(x + 0.14 + luck.randf_range(-0.008, 0.008), 0.2 + shelf * 0.42 + i * 0.03, 0.01), ["#b9bcb4 r0.5", "#8f9a94 r0.5", "#a89a72 r0.5"][luck.randi_range(0, 2)], Vector3.ZERO, 18)
				x += 0.3
			else:
				art.cylinder(0.135, 0.028, Vector3(x + 0.016, 0.32 + shelf * 0.42, 0.01), ["#b9bcb4 r0.5", "#8f9a94 r0.5", "#7c2a26 r0.5"][luck.randi_range(0, 2)], Vector3(0, 0, 90), 18)
				art.box(Vector3(0.022, 0.05, 0.002), Vector3(x + 0.016, 0.32 + shelf * 0.42, 0.146), "#ecdcb6 r0.5")
				x += 0.034
	part(art.build(), Vector3.ZERO)
	handle("Take down a can of film", Vector3(1.5, 1.7, 0.3), Vector3(0, 1.0, 0.02), _read)


func _build_ledgers() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 17
	var art := BowlingAssembly.new()
	var x := -0.82
	while x < 0.74:
		var wide := luck.randf_range(0.035, 0.06)
		var tall := luck.randf_range(0.27, 0.33)
		var color: String = ["#5e1c22 r0.6", "#1d4a48 r0.6", "#2a211a r0.6", "#6b4a2e r0.6"][luck.randi_range(0, 3)]
		var lean := 9.0 if luck.randf() < 0.12 else 0.0
		art.box(Vector3(wide, tall, 0.2), Vector3(x + wide / 2.0, 0.03 + tall / 2.0, 0.12), color, Vector3(0, 0, -lean))
		art.box(Vector3(wide * 0.96, 0.02, 0.202), Vector3(x + wide / 2.0, 0.03 + tall * 0.8, 0.12), "#d9a441 r0.6", Vector3(0, 0, -lean))
		x += wide + (0.05 if lean > 0.0 else 0.003)
	part(art.build(), Vector3.ZERO)
	handle("Open an old ledger", Vector3(1.6, 0.34, 0.2), Vector3(0, 0.2, 0.12), _read)
