class_name RomeTiringGoods
## The company's properties: the shape of each, and what one does in the hand.

const S := "rome_tiring_"
const TITLES: Dictionary[String, String] = {"dagger": "Dagger", "bladder": "Bladder of beet juice", "laurel": "Laurel wreath", "crown": "Coronet", "glove": "Burning hand", "staff": "Soothsayer's staff", "lute": "Spare lute", "letter": "Letter", "star": "Comet", "leg": "Leg of a bier", "knife": "Penknife", "verses": "Bad verses", "book": "Book with pages"}
const VERBS: Dictionary[String, String] = {"dagger": "Stab yourself", "bladder": "Burst it", "laurel": "Wear it", "crown": "Put it by", "glove": "Light it", "staff": "Thump the floor", "lute": "Play the next note", "letter": "Open it", "star": "Wave it"}
## Our own small tune, as notes 0 to 7. It never quite ends.
const TUNE: Array[int] = [4, 3, 2, 3, 1, 0, 2, 4, 5, 4, 3, 2, 1, 2, 0, 0]


## The origin is at the middle of the underside of whatever it is when it lies down.
static func item(what: String) -> ArrayMesh:
	var parts: Array = []
	match what:
		"dagger", "knife":
			var long := 0.24 if what == "dagger" else 0.09
			var edge: Array[Vector2] = [Vector2(-0.019, 0), Vector2(0.019, 0), Vector2(0.015, long * 0.8), Vector2(0, long), Vector2(-0.015, long * 0.8)]
			if what == "knife":
				edge = [Vector2(-0.008, 0), Vector2(0.008, 0), Vector2(0.006, long), Vector2(-0.007, long * 0.8)]
			parts = [[RomeTiringShapes.cut(edge, 0.006), RomeTiringShapes.at(0, 0.014, 0.02, Vector3(90, 0, 0)), "#c4c8cc"], [RomeTiringShapes.rod(0.012, 0.11, 0.015, 10), RomeTiringShapes.at(0, 0.014, -0.045, Vector3(90, 0, 0)), "#5a2a1c"]]
			if what == "dagger":
				parts.append([RomeTiringShapes.block(0.1, 0.016, 0.018), Vector3(0, 0.014, 0.012), "#b8923f"])
				parts.append([RomeTiringShapes.ball(0.034, 0.03, 0.026, 8), Vector3(0, 0.014, -0.108), "#b8923f"])
		"bladder":
			parts = [[RomeTiringShapes.ball(0.095, 0.06, 0.085, 14), Vector3(0, 0.03, 0), "#7c1638"], [RomeTiringShapes.rod(0.012, 0.03, 0.006, 8), RomeTiringShapes.at(0.052, 0.036, 0, Vector3(0, 0, -80)), "#c8a27a"], [RomeTiringShapes.ball(0.024, 0.016, 0.024, 8), Vector3(0.048, 0.036, 0), "#e8dcc0"]]
		"laurel":
			parts = RomeTiringShapes.moved(RomeTiringShapes.wreath(0.098, 0.072, "#cfa03a", 18), RomeTiringShapes.at(0, 0.02, 0))
		"crown":
			parts = [[RomeTiringShapes.turned([Vector2(0.088, 0), Vector2(0.093, 0.0), Vector2(0.095, 0.04), Vector2(0.09, 0.04), Vector2(0.088, 0)], 26), Vector3.ZERO, "#d6a13a"]]
			for i: int in 10:
				parts.append([RomeTiringShapes.rod(0.013, 0.04, 0.001, 4), Vector3(sin(TAU * i / 10.0) * 0.093, 0.058, cos(TAU * i / 10.0) * 0.093), "#e0b04a"])
				parts.append([RomeTiringShapes.ball(0.012, 0.012, 0.012, 6), Vector3(sin(TAU * i / 10.0) * 0.097, 0.02, cos(TAU * i / 10.0) * 0.097), "#8c1820" if i % 2 else "#2b5a78"])
		"glove":
			parts = [[RomeTiringShapes.ball(0.085, 0.034, 0.1, 12), Vector3(0, 0.02, 0), "#8a6a48"], [RomeTiringShapes.rod(0.036, 0.09, 0.05, 12), RomeTiringShapes.at(0, 0.024, -0.08, Vector3(-90, 0, 0)), "#6d5238"]]
			for i: int in 4:
				parts.append([RomeTiringShapes.ball(0.021, 0.022, 0.085, 8), RomeTiringShapes.at(-0.03 + i * 0.02, 0.02, 0.075 - 0.006 * absf(i - 1.5), Vector3(0, (i - 1.5) * 7.0, 0)), "#8a6a48"])
			parts.append([RomeTiringShapes.ball(0.024, 0.024, 0.07, 8), RomeTiringShapes.at(0.052, 0.02, 0.02, Vector3(0, 42, 0)), "#8a6a48"])
		"staff": # Standing.
			parts = [[RomeTiringShapes.bar([Vector3(0, 0, 0), Vector3(0.012, 0.5, 0.004), Vector3(-0.008, 1.1, 0), Vector3(0.004, 1.5, 0), Vector3(0.03, 1.62, 0), Vector3(0.09, 1.66, 0), Vector3(0.125, 1.6, 0), Vector3(0.1, 1.54, 0)], 0.017, 8), Vector3.ZERO, "#6a4a2c"], [RomeTiringShapes.rod(0.021, 0.05), Vector3(0, 0.025, 0), "#55524c"]]
		"lute": # Standing on its belly's end, strings to the front.
			parts = [[RomeTiringShapes.ball(0.3, 0.42, 0.17, 20), Vector3(0, 0.21, -0.03), "#8a4a20"], [RomeTiringShapes.ball(0.302, 0.422, 0.02, 20), Vector3(0, 0.21, 0.018), "#d3a463"], [RomeTiringShapes.rod(0.05, 0.006, -1.0, 20), RomeTiringShapes.at(0, 0.24, 0.028, Vector3(90, 0, 0)), "#2a1810"], [RomeTiringShapes.turned([Vector2(0.05, 0), Vector2(0.056, 0.003), Vector2(0.05, 0.006)], 20), RomeTiringShapes.at(0, 0.24, 0.028, Vector3(90, 0, 0)), "#5a3418"],
				[RomeTiringShapes.block(0.05, 0.36, 0.024), Vector3(0, 0.56, 0.012), "#4a2c18"], [RomeTiringShapes.block(0.052, 0.16, 0.018), RomeTiringShapes.at(0, 0.755, -0.055, Vector3(-68, 0, 0)), "#4a2c18"], [RomeTiringShapes.block(0.12, 0.014, 0.012), Vector3(0, 0.09, 0.034), "#3a2010"]]
			for i: int in 6:
				parts.append([RomeTiringShapes.rod(0.0011, 0.65, -1.0, 4), Vector3(-0.0175 + i * 0.007, 0.415, 0.036), "#efe6cc"])
				parts.append([RomeTiringShapes.rod(0.005, 0.1, 0.003, 6), RomeTiringShapes.at(0, 0.745 + 0.008 * i, -0.1 + i * 0.019 - 0.01, Vector3(0, 0, 90)), "#2a1810"])
			for i: int in 7:
				parts.append([RomeTiringShapes.block(0.052, 0.004, 0.003), Vector3(0, 0.45 + i * 0.04, 0.025), "#c8b88a"])
		"letter":
			parts = [[RomeTiringShapes.block(0.13, 0.007, 0.085), Vector3(0, 0.004, 0), "#e6d9b4"], [RomeTiringShapes.block(0.13, 0.002, 0.03), Vector3(0, 0.0085, 0.012), "#d4c495"], [RomeTiringShapes.rod(0.013, 0.005, 0.011, 12), Vector3(0, 0.011, 0.0), "#8a1a20"]]
		"star":
			var star: Array[Vector2] = []
			for i: int in 16:
				star.append(Vector2.from_angle(TAU * i / 16.0) * (0.09 if i % 2 == 0 else 0.042))
			parts = [[RomeTiringShapes.cut(star, 0.012), RomeTiringShapes.at(0.0, 0.62, 0), "#e8b93e"], [RomeTiringShapes.rod(0.008, 0.62), Vector3(0, 0.31, -0.012), "#5a3a22"]]
			for i: int in 5:
				parts.append([RomeTiringShapes.sheet(1, 10, func(u: float, v: float) -> Vector3: return Vector3(-0.05 - v * 0.34, 0.6 + i * 0.012 - 0.02 + (u - 0.5) * 0.02 + 0.03 * sin(v * 7.0 + i), 0.004 * i)), Vector3.ZERO, ["#f0d080", "#e07a30", "#f3ead0", "#d6432a", "#f0d080"][i]])
		"leg":
			parts = [[RomeTiringShapes.turned([Vector2(0, 0), Vector2(0.028, 0), Vector2(0.034, 0.03), Vector2(0.02, 0.06), Vector2(0.03, 0.2), Vector2(0.036, 0.3), Vector2(0.022, 0.36), Vector2(0.034, 0.38), Vector2(0.034, 0.44), Vector2(0.015, 0.44), Vector2(0.015, 0.5), Vector2(0, 0.5)], 14), Vector3.ZERO, "#6e4426"]]
		"verses":
			for i: int in 3:
				parts.append([RomeTiringShapes.block(0.15, 0.001, 0.21), RomeTiringShapes.at(i * 0.012, 0.002 + i * 0.002, 0, Vector3(0, i * 13.0, 0)), "#ece0c0"])
			for i: int in 7:
				parts.append([RomeTiringShapes.block(0.1 - 0.02 * (i % 3), 0.0006, 0.005), RomeTiringShapes.at(0.02, 0.0072, -0.075 + i * 0.022, Vector3(0, 26, 0)), "#3a3028"])
		"book":
			parts = [[RomeTiringShapes.block(0.15, 0.036, 0.21), Vector3(0, 0.02, 0), "#e2d6b4"], [RomeTiringShapes.block(0.16, 0.005, 0.22), Vector3(0.002, 0.0025, 0), "#5a1f1c"], [RomeTiringShapes.block(0.16, 0.005, 0.22), Vector3(0.002, 0.0405, 0), "#5a1f1c"], [RomeTiringShapes.block(0.006, 0.042, 0.22), Vector3(-0.077, 0.0215, 0), "#5a1f1c"], [RomeTiringShapes.block(0.03, 0.002, 0.03), RomeTiringShapes.at(0.07, 0.044, 0.1, Vector3(0, 45, 0)), "#e2d6b4"]]
	return RomeTiringShapes.joined(parts)


## The same thing for the player's hands.
static func held(what: String) -> Held:
	var size := {"staff": Vector3(0.12, 0.06, 0.12), "lute": Vector3(0.3, 0.8, 0.18), "star": Vector3(0.2, 0.7, 0.05), "leg": Vector3(0.07, 0.5, 0.07)}.get(what, Vector3(0.14, 0.05, 0.16)) as Vector3
	var made := Held.new(StringName("tiring_" + what), TITLES[what], size)
	made.verb = VERBS.get(what, "")
	var body := MeshInstance3D.new()
	body.mesh = item(what)
	made.add_child(body)
	match what:
		"dagger":
			made.pose = Transform3D(Basis.from_euler(Vector3(0.5, 0.35, 0.2)), Vector3(0.2, -0.22, -0.46))
			_make_dagger(made, body)
		"bladder":
			made.pose = Transform3D(Basis.from_euler(Vector3(0.3, -0.4, 0)), Vector3(0.17, -0.2, -0.42))
			made.on_use = func(player: Player) -> void:
				Sounds.play(player, S + "pop", Vector3(0, 1.2, 0), -3.0)
				Captions.say(player, ["Beet juice, down to the elbows. It washes out of everything but the lace.", "It bursts on the word “hands”. That took a month to learn.", "Warm, purple and a little sweet. Nobody was hurt but the beet."][randi() % 3])
				_spatter(player)
				Hands.of(player).discard()
		"laurel":
			made.pose = Transform3D(Basis.from_euler(Vector3(0.7, 0, 0)), Vector3(0.12, -0.22, -0.46))
			made.on_use = func(player: Player) -> void:
				Hands.of(player).discard()
				Sounds.play(player, S + "cloth", Vector3(0, 1.4, 0), -10.0)
				if RomeTiringWorn.hat_on(player) != "laurel":
					RomeTiringWorn.change(player, "laurel")
		"crown":
			made.pose = Transform3D(Basis.from_euler(Vector3(0.35, 0, 0)), Vector3(0.1, -0.2, -0.42))
			made.on_use = func(player: Player) -> void:
				var times := int(made.data.get("times", 0)) + 1
				made.data["times"] = times
				var push := 0.3 / times # "Every time gentler than other."
				var tween := body.create_tween()
				tween.tween_property(body, "position", Vector3(0.05, 0.02, -push), 0.25 + 0.1 * times).set_trans(Tween.TRANS_SINE)
				tween.tween_property(body, "position", Vector3.ZERO, 0.5 + 0.2 * times).set_trans(Tween.TRANS_SINE)
				Captions.say(player, ["You put it by with the back of your hand, thus.", "You put it by again, but gentler.", "The third time, very gently. In the distance people shout.", "Four is not in the play. You hold on to it a moment."][mini(times, 4) - 1])
				if times == 3:
					Sounds.play(player, S + "shout", Vector3(0, 1, 6), -18.0)
		"glove":
			made.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0.15, 0.25)), Vector3(-0.17, -0.2, -0.42))
			var fire: Array[MeshInstance3D] = []
			for i: int in 4:
				var flame := RomeFlame.add(made, Vector3(-0.03 + i * 0.022, 0.035, 0.06 + 0.02 * (i % 2)), 0.1 - 0.012 * absf(i - 1.5))
				flame.visible = false
				fire.append(flame)
			made.on_use = func(player: Player) -> void:
				var now := not fire[0].visible
				for flame: MeshInstance3D in fire:
					flame.visible = now
				made.verb = "Put it out" if now else "Light it"
				Hands.of(player).describe()
				Sounds.play(player, "rome_light" if now else "rome_snuff", Vector3(0, 1.4, 0), -8.0)
				Captions.say(player, "“... and yet his hand,\nNot sensible of fire remain’d unscorch’d.”" if now else "Unscorched. It smells of brandy.")
		"staff":
			made.pose = Transform3D(Basis.from_euler(Vector3(-0.08, 0, 0.05)), Vector3(0.32, -1.42, -0.62))
			made.on_use = func(player: Player) -> void:
				var tween := body.create_tween()
				tween.tween_property(body, "position:y", 0.08, 0.18).set_trans(Tween.TRANS_SINE)
				tween.tween_property(body, "position:y", 0.0, 0.08)
				tween.tween_callback(func() -> void: Sounds.play(player, S + "staff", Vector3.ZERO, -2.0))
				var times := int(made.data.get("times", 0)) + 1
				made.data["times"] = times
				if times % 3 == 1:
					Captions.say(player, "It sounds like news.")
		"lute":
			made.pose = Transform3D(Basis.from_euler(Vector3(0.1, 0.2, -0.95)), Vector3(-0.14, -0.3, -0.5))
			made.on_use = func(player: Player) -> void:
				var at := int(made.data.get("at", 0))
				Sounds.play(player, S + "note_%d" % TUNE[at % TUNE.size()], Vector3(0, 1.2, 0), -4.0)
				made.data["at"] = at + 1
				if (at + 1) % TUNE.size() == 0:
					Captions.say(player, "It was a sleepy tune, and that was all of it anybody stayed awake for.")
		"letter":
			made.pose = Transform3D(Basis.from_euler(Vector3(1.0, 0, 0)), Vector3(0.08, -0.12, -0.32))
			made.on_use = func(player: Player) -> void:
				Sounds.play(player, "page", Vector3(0, 1.4, 0), -8.0)
				Captions.say(player, "“Brutus, thou sleep’st: awake and see thyself.”\nThey are all the same letter, in several hands.", 5.0)
		"star":
			made.pose = Transform3D(Basis.from_euler(Vector3(-0.15, -0.3, -0.15)), Vector3(0.2, -0.68, -0.6))
			made.on_use = func(player: Player) -> void:
				var tween := body.create_tween()
				tween.tween_property(body, "rotation:z", 0.7, 0.35).set_trans(Tween.TRANS_SINE)
				tween.tween_property(body, "rotation:z", -0.7, 0.7).set_trans(Tween.TRANS_SINE)
				tween.tween_property(body, "rotation:z", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
				Captions.say(player, "The heavens themselves, on a stick.")
		"leg":
			made.pose = Transform3D(Basis.from_euler(Vector3(-0.5, 0, 0.3)), Vector3(0.24, -0.5, -0.55))
	return made


## The blade is a part of its own, so that it can slide.
static func _make_dagger(made: Held, body: MeshInstance3D) -> void:
	body.mesh = RomeTiringShapes.joined([[RomeTiringShapes.rod(0.013, 0.12, 0.016, 10), RomeTiringShapes.at(0, 0.014, -0.05, Vector3(90, 0, 0)), "#5a2a1c"], [RomeTiringShapes.block(0.1, 0.016, 0.018), Vector3(0, 0.014, 0.012), "#b8923f"], [RomeTiringShapes.ball(0.034, 0.03, 0.026, 8), Vector3(0, 0.014, -0.112), "#b8923f"]])
	var blade := MeshInstance3D.new()
	blade.mesh = RomeTiringShapes.joined([[RomeTiringShapes.cut([Vector2(-0.019, 0), Vector2(0.019, 0), Vector2(0.015, 0.19), Vector2(0, 0.24), Vector2(-0.015, 0.19)], 0.006), RomeTiringShapes.at(0, 0.014, 0.02, Vector3(90, 0, 0)), "#c4c8cc"]])
	made.add_child(blade)
	made.on_use = func(player: Player) -> void:
		var times := int(made.data.get("times", 0)) + 1
		made.data["times"] = times
		var tween := made.create_tween()
		tween.tween_property(made, "rotation", made.pose.basis.get_euler() + Vector3(0.3, PI * 0.86, 0), 0.25).set_trans(Tween.TRANS_SINE)
		tween.tween_property(blade, "scale:z", 0.06, 0.08)
		tween.parallel().tween_callback(func() -> void: Sounds.play(player, S + "blade", Vector3(0, 1.2, 0), -4.0))
		tween.tween_interval(0.5)
		tween.tween_property(blade, "scale:z", 1.0, 0.07)
		tween.parallel().tween_callback(func() -> void: Sounds.play(player, S + "blade_out", Vector3(0, 1.2, 0), -10.0))
		tween.tween_property(made, "rotation", made.pose.basis.get_euler(), 0.3).set_trans(Tween.TRANS_SINE)
		Captions.say(player, ["The blade goes up into the handle, and you do not.", "Dead again. The spring wants oil.", "Et cetera."][(times - 1) % 3])


## A few drops on the floor, which dry and are gone.
static func _spatter(player: Player) -> void:
	var floors := FloorManager.containing(player)
	var home: Node = player.get_parent() if floors == null else floors
	var ahead := Vector3(0, 0, -0.75).rotated(Vector3.UP, player.yaw)
	var parts: Array = []
	for i: int in 9:
		var wide := 0.05 + 0.16 * absf(sin(i * 5.3))
		parts.append([RomeTiringShapes.rod(wide * 0.5, 0.002, -1.0, 12), Vector3(sin(i * 2.4) * 0.05 * i, 0.004 + i * 0.0006, cos(i * 2.4) * 0.05 * i), "#6b1230"])
	var stain := MeshInstance3D.new()
	stain.mesh = RomeTiringShapes.joined(parts)
	home.add_child(stain)
	stain.global_position = player.global_position + ahead
	Blocks.light_from_probes(stain)
	var tween := stain.create_tween()
	tween.tween_interval(25.0)
	tween.tween_property(stain, "scale", Vector3(0.01, 1, 0.01), 6.0)
	tween.tween_callback(stain.queue_free)
