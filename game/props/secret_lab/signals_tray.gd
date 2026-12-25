extends Prop
## A tray of cards that somebody has punched already, one for each program.


func _ready() -> void:
	for i: int in LabSignalsPrograms.CARDS.size():
		var card := LabSignalsPrograms.CARDS[i]
		var z := 0.1 - i * 0.042
		var stand := pivot(Vector3(0, 0.055, z))
		stand.rotation.x = -0.22
		part(LabSignalsKit.panel("card"), Vector3(0, 0.055 + i * 0.012, 0), stand)
		box(Vector3(0.187, 0.082, 0.012), Vector3(0, 0.055 + i * 0.012, -0.0075), "#d8caa2 r0.9", stand)
		var tab := rounded(Vector3(0.085, 0.024, 0.003), 0.001, Vector3(-0.045 + (i % 2) * 0.09, 0.105 + i * 0.012, 0), "#b7a27c r0.6" if i % 2 == 0 else "#e4dfcd r0.6", stand)
		words(String(card[0]).get_slice(" ", 0), 0.013, Vector3(0, 0, 0.002), Color("2b2822"), "typed", tab)
		var pick := handle("Take a card: %s" % String(card[1]).to_lower(), Vector3(0.18, 0.03, 0.036), Vector3(0, 0.106 + i * 0.012, 0.0), func(player: Player) -> void:
			sound("lab_signals_card", Vector3(0, 0.1, 0), -8.0, 1.2)
			Hands.of(player).take(LabSignalsCard.held(self, card[0])), stand)
		pick.name = "Card%d" % (i + 1)
