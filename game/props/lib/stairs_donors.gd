extends Prop
## The names of those who gave. One is worn away by hands, and one was cut
## so lately that its dust is still on the ledge.

const COLUMNS: Array[PackedStringArray] = [
	["Augusta Lanthorn", "J. P. Morrow", "The Misses Quill", "Everett Dunmore", "Two Brothers, Bakers", "Clara Whitlock", "Ezra Pennant, Pilot", "Society of Night Nurses", "Harold Ames Tully", "A Gentleman, Owing"],
	["Percival Pym", "Funmi Adeyemi", "Tobias Wren", "R. Halloran, M.D.", "Edith Sorrel", "The Night Desk", "Ruth Abelman", "Local 9, Window Washers", "Otto Lindqvist", "Fourth Grade, P.S. 28"],
	["Winifred Stokes", "", "Ladies' Chess Circle", "Bartholomew Finch", "Mr. and Mrs. Ng", "Crew of the Late Ferry", "Dolores Vega", "Anonymous (Twice)", "Cornelius Hale", ""],
]
const INK := Color("675a40")
const ROW := 0.142


func _ready() -> void:
	words("GIVEN BY", 0.13, Vector3(0, 2.08, 0.032), INK, "serif_bold")
	for column: int in 3:
		var x := (column - 1) * 0.94
		var lines := words("\n".join(COLUMNS[column]), 0.062, Vector3(x, 1.02, 0.032), INK, "serif")
		lines.line_spacing = 64.0 * ROW / 0.062 - lines.font.get_height(64)
		lines.visibility_range_end = 14.0
	# Everyone touches this one on the way up.
	var worn := words("El  a   La   h rn", 0.062, Vector3(0.94, _row(1), 0.0315), Color(INK, 0.22), "serif")
	worn.visibility_range_end = 5.0
	part(Shapes.sphere(Vector3(0.62, 0.11, 0.004), Blocks.material("#e6deca r0.18")), Vector3(0.94, _row(1), 0.03))
	# The newest: sharp, and pale inside.
	words("Ivy", 0.062, Vector3(0.94, _row(9), 0.032), Color("fbf7ea"), "serif")
	words("Ivy", 0.062, Vector3(0.9385, _row(9) + 0.0015, 0.0322), Color("4a3f2b"), "serif").visibility_range_end = 6.0
	var look := station("Read the names", "Those who gave.     One name is gone. One is very new.", Vector3(2.8, 1.9, 0.08), Vector3(0, 1.3, 0.04), Vector3(0, 1.16, 1.75), Vector3(0, 1.14, 0))
	look.event_name = &"item_read"
	handle("Brush the ledge", Vector3(0.7, 0.1, 0.2), Vector3(0.92, 0.04, 0.12), func(_player: Player) -> void: Captions.say(self, "Stone dust. It was cut today."))


func _row(line: int) -> float:
	return 1.02 + (4.5 - line) * ROW
