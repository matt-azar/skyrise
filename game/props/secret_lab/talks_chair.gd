extends Prop
## One of the other chairs, for whatever shape the visitor turned out to have. The
## interview remembers which were tried.

@export var letter := "B"
@export var card := Vector3(0, 0.6, -0.25)
@export var tilt := 12.0


func _ready() -> void:
	var board := part(LabTalksKit.join([[LabTalksKit.printed("chair_" + letter.to_lower(), 0.13), Vector3(0, 0, 0.003)], [LabTalksKit.box(Vector3(0.196, 0.13, 0.004), "#d8d0b8 r0.9"), Vector3.ZERO]]), card)
	board.rotation_degrees.x = -tilt
	for seat: Node in find_children("*", "Seat", false, false):
		(seat as Seat).used.connect(func(_player: Player) -> void:
			sound("lab_talks_creak", Vector3(0, 0.4, 0), -16.0, randf_range(0.9, 1.2))
			var interview := LabTalksInterview.of(self)
			if interview != null:
				interview.note_seat(letter))
