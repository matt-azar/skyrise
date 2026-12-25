extends Prop
## The words around the top of the Reading Room, in gilt on lapis.
##
## From Milton's Areopagitica, Bacon's essay Of Studies, The Tempest, and Dickinson.

const SOUTH := "A GOOD BOOK IS THE PRECIOUS LIFE-BLOOD OF A MASTER SPIRIT, EMBALMED AND TREASURED UP ON PURPOSE TO A LIFE BEYOND LIFE"
const NORTH := "READING MAKETH A FULL MAN; CONFERENCE A READY MAN; AND WRITING AN EXACT MAN"
const WEST := "MY LIBRARY WAS DUKEDOM LARGE ENOUGH"
const EAST := "THERE IS NO FRIGATE LIKE A BOOK"
const BY: Array[String] = ["MILTON", "BACON", "SHAKESPEARE", "DICKINSON"]
const TALL := 0.36 ## Of a capital letter, in meters.
const LEVEL := 0.29
const PROUD := 0.056

@export var side := 19.85
@export var north := -6.7
@export var south := 6.7


func _ready() -> void:
	_carve(SOUTH, BY[0], Vector3(0, LEVEL, south - PROUD), PI, side * 2.0 - 1.6)
	_carve(NORTH, BY[1], Vector3(0, LEVEL, north + PROUD), 0.0, side * 2.0 - 1.6)
	_carve(WEST, BY[2], Vector3(-side + PROUD, LEVEL, 0), PI / 2.0, south - north - 0.8)
	_carve(EAST, BY[3], Vector3(side - PROUD, LEVEL, 0), -PI / 2.0, south - north - 0.8)


func _carve(text: String, by: String, at: Vector3, turn: float, room: float) -> void:
	var line := "%s   ·   %s" % [text, by]
	var label := words(line, 0.5, at, Color("d8b15a"), "serif_bold")
	label.font_size = 96
	label.pixel_size = TALL / 64.0
	label.rotation.y = turn
	label.double_sided = false
	var long := label.font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x * label.pixel_size
	label.pixel_size *= minf(1.0, room / long)
	label.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
