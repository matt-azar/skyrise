extends Prop
## Whales as they were reported, carved to one scale: five millimeters to a foot.
## The words are from the hundred-and-fifth chapter.

const FOOT := 0.005
## Where each one's middle is on the board, in the order of the words.
const PLACES: Array[Vector2] = [Vector2(0.15, 2.2), Vector2(-1.1, 1.62), Vector2(0.98, 1.6), Vector2(-1.5, 1.08), Vector2(-0.6, 1.08)]
const MAN := Vector2(0.18, 1.045)
const TODAY := Vector2(1.3, 1.02)


func _ready() -> void:
	var known: Array = MobyLibraryShapes.words().scale
	var woods: Array[String] = ["#54402c r0.5", "#6b4a2a r0.5", "#3c2f2a r0.5", "#4a3a2a r0.5", "#ddd2b8 r0.5"]
	var pieces: Array[Array] = []
	for i: int in known.size():
		var long := float(known[i][1]) * FOOT
		var at := Vector3(PLACES[i].x, PLACES[i].y, 0.03 + long * 0.02)
		pieces.append([MobyLibraryShapes.whale(long, "right" if i == 2 else "sperm" if i in [0, 3] else "slim", woods[i]), Transform3D(Basis.from_scale(Vector3(1, 0.85 if i == 0 else 1.0, 0.35 if i < 3 else 0.7)), at)])
		var low := -0.13 * long * 0.85 - 0.05 if i < 3 else -0.075
		var label := words("%s, %s." % [known[i][0], known[i][2]], [0.075, 0.04, 0.04, 0.027, 0.027][i], at * Vector3(1, 1, 0) + (Vector3(0.3, 0.12, 0.27) if i == 0 else Vector3(0, low, 0.026)), Color("e6dabb"), "serif_italic")
		label.shaded = true
		label.visibility_range_end = 9.0
		if i >= 3:
			label.width = 0.8 / label.pixel_size
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var said: Array = known[i]
		handle("Look at " + String(said[0]).replace("The ", "the ").replace("A Sperm", "a Sperm").replace("An Ice", "an Ice"), Vector3(long, maxf(0.24 * long, 0.16), 0.12), at, func(_player: Player) -> void:
			sound("moby_library_ivory", at, -16.0, 0.8)
			Captions.say(self, ["Eight hundred feet. He had it from somebody.", "Three hundred and sixty feet. The Dane was a member of an academy.", "Three hundred and twenty-eight. Lacépède had read about whales for years.", "A hundred feet, by men who had been bitten by one.", "Seventy, by tape. It had been dead some time."][known.find(said)]))
	pieces.append([MobyLibraryShapes.peg(6.0 * FOOT, "#6e2a22 r0.8"), Vector3(MAN.x, MAN.y, 0.05)])
	part(Ironwork.join(pieces, "moby_library_scale"), Vector3.ZERO)
	var man := words("A man, six feet.", 0.027, Vector3(MAN.x, MAN.y - 0.04, 0.026), Color("e6dabb"), "serif_italic")
	man.shaded = true
	man.visibility_range_end = 9.0
	var verdict := words("“%s”" % MobyLibraryShapes.words().scale_verdict, 0.036, Vector3(TODAY.x, TODAY.y, 0.026), Color("e2c27a"), "serif")
	verdict.width = 1.3 / verdict.pixel_size
	verdict.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	verdict.shaded = true
