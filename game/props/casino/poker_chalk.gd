class_name CasinoPokerChalk
extends Prop
## The chalk board: who sits at the feature table and what they have. It is corrected after
## each hand, though nobody is seen to do it.

@export var table := "PokerFeature"

var _names: Label3D
var _sums: Label3D


func _ready() -> void:
	add_to_group(CasinoPokerTable.GROUP)
	words("FEATURE TABLE", 0.085, Vector3(0, 2.02, 0.04), Color("f2e6c8"), "deco")
	words("Texas hold'em, no limit", 0.05, Vector3(0, 1.93, 0.04), Color("f0c878"), "hand")
	_names = words("", 0.066, Vector3(-0.58, 1.48, 0.04), Color("eef0e2"), "hand")
	_names.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_sums = words("", 0.066, Vector3(0.58, 1.48, 0.04), Color("eef0e2"), "hand")
	_sums.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_write([], 0)
	FloorManager.when_complete(count_again)


func count_again() -> void:
	var feature := get_parent().get_node_or_null(table) as CasinoPokerTable
	if feature != null:
		_write(feature.stacks, feature.won)


func _write(stacks: Array[int], won: int) -> void:
	var names: Array[String] = []
	var sums: Array[String] = []
	for i: int in CasinoPokerChairs.FEATURE.size():
		names.append(String(CasinoPokerChairs.FEATURE[i].name).capitalize())
		var has := stacks[i + 1] if stacks.size() > i + 1 else 100
		sums.append(str(has) if has > 0 else "gone")
	names.append_array(["Ivy", "You"] as Array[String])
	sums.append("1")
	sums.append("%d pot%s" % [won, "" if won == 1 else "s"] if won > 0 else "seat open")
	_names.text = "\n".join(names)
	_sums.text = "\n".join(sums)
