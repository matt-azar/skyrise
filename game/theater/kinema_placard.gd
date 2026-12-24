class_name KinemaPlacard
extends Prop
## A card about one exhibit, on a brass stand or on the wall.

## Title, date and words, by exhibit.
const CARDS: Dictionary[String, Array] = {
	"cabinet": ["The Cabinet of\nMoving Pictures", "Second floor of the Halcyon",
			"Everything here pretends to move. Nothing here does. The rest is done by your eye, which would rather be fooled than see a gap.\n\nPlease touch the exhibits. They were made for hands."],
	"zoetrope": ["Zoetrope", "Described 1834. Sold as a toy from 1866.",
			"William George Horner called his the Daedaleum, and nobody bought one. William Lincoln patented this kind in the United States in 1867, and Milton Bradley sold it.\n\nLook through the slots, not over the rim. The dog's strip has one picture too many, so he wanders."],
	"phenakistoscope": ["Phenakistoscope", "Belgium and Vienna, 1833",
			"Joseph Plateau and Simon Stampfer each made one within weeks of the other. Neither had heard of the other.\n\nStand behind the disc and watch the mirror through the slots. Only one person can see it at a time. These three discs were printed in Vienna."],
	"horse": ["The Horse in Motion", "Palo Alto, June 19, 1878",
			"Twelve cameras in a row took one stride of the mare Sallie Gardner, about a twenty-fifth of a second apart. Leland Stanford paid for it. The photographer was Eadweard Muybridge.\n\nIn plates 2 and 3 all four feet are off the ground. In plate 12 she has stopped. Stop cranking and she will too."],
	"lantern": ["Magic Lantern", "In use from about 1659",
			"Christiaan Huygens had one by 1659 and drew Death taking off his own head for it. He was later embarrassed by the whole thing.\n\nThe chromatrope, two painted glasses turned against each other, was on show in London by 1841. One of these slides came without a label."],
	"thaumatrope": ["Thaumatrope", "London, 1825",
			"A card with half a picture on each side. Doctor John Ayrton Paris is usually given the credit.\n\nWind the strings and let go. The bird is in the cage for as long as you keep it turning."],
	"shadows": ["Shadow Theater", "Paris, 1880s",
			"The Chat Noir, a cabaret in Montmartre, put on shadow plays by Henri Rivière from the 1880s to 1896. Its figures were cut from cardboard, then from zinc. These are paper.\n\nThere are three figures."],
	"machine": ["Untitled Machine", "Not yet invented",
			"It will show every visitor a different picture and remember which one they liked. It will not need an operator, or a dark room, or an audience.\n\nThe plinth was measured in advance and is the correct size. Please do not lean on the machine."],
}
const CARD := Vector2(0.34, 0.27)
const INK := Color(0.13, 0.08, 0.05)
const RED := Color(0.36, 0.05, 0.05)

@export var exhibit := "cabinet"
## Flat on a wall, with the prop's origin against it. Otherwise on its stand.
@export var on_wall := false
## The middle of a card on a wall.
@export var height := 1.45


func _ready() -> void:
	var words_here: Array = CARDS.get(exhibit, CARDS.cabinet)
	var board := pivot(Vector3(0, height, 0.02) if on_wall else Vector3(0, 1.06, 0.0))
	if not on_wall:
		board.rotation.x = deg_to_rad(-38)
		lathe([Vector2(0, 0), Vector2(0.13, 0), Vector2(0.13, 0.012), Vector2(0.1, 0.026), Vector2(0.03, 0.036), Vector2(0.013, 0.05), Vector2(0.013, 1.0),
				Vector2(0.026, 1.01), Vector2(0.02, 1.03), Vector2(0, 1.03)], Vector3.ZERO, "brass")
		Blocks.add_shape(self, "Post", Vector3(0.2, 1.06, 0.2), Vector3(0, 0.53, 0))
	rounded(Vector3(CARD.x + 0.036, CARD.y + 0.036, 0.02), 0.006, Vector3.ZERO, "brass", board)
	box(Vector3(CARD.x, CARD.y, 0.004), Vector3(0, 0, 0.0095), "#dccfa8 r0.85 g0.22", board)
	var lines := String(words_here[0]).count("\n") + 1
	var top := CARD.y / 2.0 - 0.032
	_text(words_here[0], 0.0235, top - (lines - 1) * 0.012, RED, "deco", board)
	top -= lines * 0.0245
	_text(words_here[1], 0.0125, top, INK, "serif_bold", board)
	var body := _text(String(words_here[2]).replace("\n\n", "\n\u00a0\n"), 0.0158, top - 0.015, INK, "serif", board)
	body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.width = (CARD.x - 0.036) / body.pixel_size
	body.position.x = 0.018 - CARD.x / 2.0
	var normal := board.basis.z
	var reader := station("Read the placard", "", Vector3(0.4, 0.34, 0.14), board.position, board.position + normal * 0.45, board.position)
	reader.field_of_view = 45.0
	reader.event_name = &"item_read"
	reader.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"interact"):
			reader.leave())
	Blocks.light_from_probes(self)


func _text(said: String, size: float, y: float, color: Color, font: String, board: Node3D) -> Label3D:
	var label := words(said, size, Vector3(0, y, 0.013), color, font, board)
	label.shaded = true
	label.visibility_range_end = 9.0
	return label
