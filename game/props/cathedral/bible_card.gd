extends Prop
## The card of lessons beside the great Bible. Choosing one opens the Bible there.

const LESSONS: Array[Array] = [
	["Advent Sunday", "Isaiah 40:1"],
	["Saint Maren, December 13", "Psalm 107:23"],
	["Christmas Eve", "Luke 2:1"],
	["New Year’s Day", "Ecclesiastes 3:1"],
	["Easter Day", "John 20:1"],
	["Blessing of the boats", "Mark 4:35"],
	["Harvest", "Ruth 2:1"],
	["Funerals", "1 Corinthians 15:51"],
]
const WIDE := 0.30
const TALL := 0.31
const TOP := 0.092
const ROW := 0.028

@export var lectern := "BibleBook"
## Degrees it leans back from upright.
@export var lean := 45.0


func _ready() -> void:
	var card := pivot(Vector3.ZERO)
	card.rotation.x = deg_to_rad(-lean)
	var ink := Color("241c14")
	rounded(Vector3(WIDE + 0.022, TALL + 0.022, 0.010), 0.004, Vector3(0, 0, -0.0065), "#a8843f r0.35 m0.6", card)
	box(Vector3(WIDE, TALL, 0.004), Vector3.ZERO, "#e4dabd r0.9", card)
	words("Lessons", 0.026, Vector3(0, TALL / 2.0 - 0.030, 0.003), ink, "serif_bold", card)
	for i: int in LESSONS.size():
		var y := TOP - ROW * i
		var day := words(LESSONS[i][0], 0.0140, Vector3(-WIDE / 2.0 + 0.016, y, 0.003), ink, "serif_italic", card)
		day.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var where := words(LESSONS[i][1], 0.0140, Vector3(WIDE / 2.0 - 0.016, y, 0.003), ink, "serif", card)
		where.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		handle("Read " + LESSONS[i][1], Vector3(WIDE, ROW, 0.012), Vector3(0, y, 0.006), _open.bind(LESSONS[i][1]), card)


func _open(player: Player, reference: String) -> void:
	var goal := CathedralBible.parse(reference)
	var there := get_parent().get_node_or_null(lectern) as CathedralBibleLectern
	if there != null:
		there.read_at(player, goal.chapter, goal.verse)
	else:
		CathedralBibleReader.open_bible(player, goal.chapter, goal.verse)
