extends Prop
## The craft table's box of paper stars. Each one has a wish on the back.

const WISHES: Array[String] = ["I wish it was six.", "I wish I was a pigeon.", "I wish for a dog or else a moon.", "I wish to be on TV. (I am?)", "I wish you were here. Oh, good."]

var _given := 0


func _ready() -> void:
	for i: int in 8:
		AtticKit.cut(self, AtticKit.star(0.045), 0.002, Vector3(sin(i * 2.1) * 0.05, 0.035 + i * 0.003, cos(i * 2.1) * 0.035), [AtticKit.ORANGE, AtticKit.MUSTARD, AtticKit.TEAL][i % 3], Vector3(-PI / 2.0, 0, i * 0.8))
	AtticKit.fuse(self)
	handle("Take a paper star", Vector3(0.26, 0.1, 0.2), Vector3(0, 0.05, 0), func(player: Player) -> void:
		var held := Held.new(&"paper_star", "Paper star", Vector3(0.12, 0.01, 0.12))
		AtticKit.cut(held, AtticKit.star(0.06), 0.002, Vector3(0, 0.002, 0), AtticKit.MUSTARD, Vector3(-PI / 2.0, 0, 0))
		held.pose = Transform3D(Basis(Vector3.RIGHT, 1.1), Vector3(0.14, -0.13, -0.34))
		var wish := WISHES[_given % WISHES.size()]
		_given += 1
		held.verb = "Read the back"
		held.on_use = func(by: Player) -> void: Captions.say(by, "\"%s\"" % wish)
		Hands.of(player).take(held))
