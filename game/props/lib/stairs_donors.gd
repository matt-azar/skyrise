extends Prop
## The names of the library's donors. One is worn away where hands touch it.

const COLUMNS: Array[String] = [
	"Augusta Lanthorn\nJ. P. Morrow\nThe Misses Quill\nEverett Dunmore\nBellini Brothers\nClara Whitlock\nEzra Pennant\nSociety of Night Nurses\nHarold Ames Tully\nGeorge Attwater",
	"Percival Pym\nFunmi Adeyemi\nTobias Wren\nR. Halloran, M.D.\nEdith Sorrel\nMargaret Oakes\nRuth Abelman\nLocal 9, Window Washers\nOtto Lindqvist\nFourth Grade, P.S. 28",
	"Winifred Stokes\n\nLadies' Chess Circle\nBartholomew Finch\nMr. and Mrs. Ng\nHarbor Pilots' Association\nDolores Vega\nAnonymous\nCornelius Hale\nSamuel Isaacs",
]
const INK := Color("675a40")
const ROW := 0.142


func _ready() -> void:
	words("GIVEN BY", 0.13, Vector3(0, 2.08, 0.032), INK, "serif_bold")
	for column: int in 3:
		var x := (column - 1) * 0.94
		var lines := words(COLUMNS[column], 0.062, Vector3(x, 1.02, 0.032), INK, "serif")
		lines.line_spacing = 64.0 * ROW / 0.062 - lines.font.get_height(64)
		lines.visibility_range_end = 14.0
	var worn := words("El  a   La   h rn", 0.062, Vector3(0.94, _row(1), 0.0315), Color(INK, 0.22), "serif")
	worn.visibility_range_end = 5.0
	part(Shapes.sphere(Vector3(0.62, 0.11, 0.004), Blocks.material("#e6deca r0.18")), Vector3(0.94, _row(1), 0.03))
	var look := station("Read the names", "", Vector3(2.8, 1.9, 0.08), Vector3(0, 1.3, 0.04), Vector3(0, 1.16, 1.75), Vector3(0, 1.14, 0))
	look.event_name = &"item_read"


func _row(line: int) -> float:
	return 1.02 + (4.5 - line) * ROW
