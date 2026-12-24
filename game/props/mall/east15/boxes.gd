extends RefCounted
## The boxed toys and games of Tumblewick's: where their art is on the sheets,
## and what it says on the back.

const Kit := preload("res://game/props/mall/east15/kit.gd")

const GAMES: Array[Array] = [
	["Don't Wake the Janitor", "Players: 2 to 6, on tiptoe. If he wakes, you mop."],
	["Escalator!", "Move up one. Move down one. The average game lasts until closing."],
	["Lost Sock", "Contains one sock. The other is somewhere in this store."],
	["Merger", "The last player who still has friends loses."],
	["Pigeon Tycoon", "Buy low. Coo high. 40 plastic crumbs included."],
	["Whose Turn Is It?", "The rules are clear on everything but that."],
	["Hotel Panic", "Everyone checks in. Nobody has checked the rules."],
	["Guess My Floor", "Thirty questions. The answer is always one you've been to."],
	["Octopus Tag", "You need eight players, or one very flexible one."],
	["The Quiet Game", "First to speak loses. This box was opened in 1974, and nobody has."],
	["Moon Golf", "Par is 238,900 miles."],
	["Teapot Tempest", "A storm for 2 to 4. Cups not included in the damages."],
	["Snakes", "It is just the snakes."],
	["Keeper of the Light", "For 1 player. Average playing time: all winter."],
	["Lemonade Dispute", "She said a nickel. He said a dime. You be the judge."],
	["1000 Pieces of Sky", "998 of them are the same blue. The other two are missing."],
]
const TOYS: Array[Array] = [
	["Robo-Butler", "Says six phrases. Five of them are 'Hm.'"],
	["Comet Cadet", "Press his badge and he asks how long he has been gone."],
	["My First Elevator", "Two floors, one button, real waiting."],
	["Tickle Yeti", "Do not tickle after midnight, in a tent, or at altitude."],
	["Deep Bob", "Sinks at once. Surfaces when the bath is over."],
	["Dino Dentist", "32 teeth. One of them is load-bearing."],
	["Glow Goo", "It glows. It goos. It knows its box."],
	["Grand Top", "World record: still going, please don't lean on the table."],
	["Tiny Grand", "Plays every note, as long as it is one of these eight."],
	["Kite No. 9", "String not included. We learned that eight times."],
	["Little Mayor", "Comes with a ribbon, scissors and nine excuses."],
	["Bubble Baron", "An empire that lasts four to seven seconds."],
	["Sleepy Whale", "Snores for eight hours. Has no switch."],
	["Tin Racer", "0 to baseboard in two seconds."],
	["Pocket Volcano", "Pocket not included, or responsible."],
	["Junior Locksmith", "The key is inside the box. The box is locked."],
	["Castle in a Box", "Drawbridge works. Peasants grumble. Moat by others."],
	["Talking Cans", "Two cans, one string. The other end is already taken."],
	["Star Scope", "What you see through it stopped happening long ago."],
	["Roll-Along Duck", "It follows you home. Returns are not accepted, or possible."],
]


static func count(sheet: String) -> int:
	return GAMES.size() if sheet == "games" else TOYS.size()


static func size(sheet: String) -> Vector3:
	return Vector3(0.36, 0.295, 0.055) if sheet == "games" else Vector3(0.29, 0.364, 0.13)


## Adds one box to a kit. Games lying flat show their sides.
static func add(kit: Kit, sheet: String, pick: int, place: Transform3D, flat := false) -> void:
	var shape := size(sheet)
	if sheet == "toys":
		var corner := Vector2(pick % 5 * 204, pick / 5 * 256) / 1024.0
		kit.picture(shape, place, Rect2(corner, Vector2(204, 256) / 1024.0), corner + Vector2(0.002, 0.03))
		return
	var cell := Vector2(pick % 4, pick / 4) * 0.25
	var cover := Rect2(cell, Vector2(0.25, 0.205))
	var side := Rect2(cell + Vector2(0, 0.206), Vector2(0.25, 0.043))
	if flat:
		kit.picture(Vector3(shape.x, shape.z, shape.y), place, side, cell + Vector2(0.18, 0.21), cover)
	else:
		kit.picture(shape, place, cover, cell + Vector2(0.18, 0.21))


static func held(sheet: String, pick: int) -> Held:
	var about: Array = GAMES[pick] if sheet == "games" else TOYS[pick]
	var shape := size(sheet)
	var item := Held.new(StringName("toy_box:%s:%d" % [sheet, pick]), about[0], shape)
	item.pose = Transform3D(Basis.from_euler(Vector3(0.12, -0.18, 0)), Vector3(0.17, -0.36, -0.62))
	var kit := Kit.new()
	add(kit, sheet, pick, Kit.at(0, shape.y / 2.0, 0))
	var model := MeshInstance3D.new()
	model.mesh = kit.art_mesh(sheet)
	item.add_child(model)
	item.verb = "Read the back"
	item.on_use = func(player: Player) -> void:
		Sounds.play(player.camera, "tile", Vector3(0, -0.2, -0.4), -14.0, 0.8)
		Captions.say(player, about[1])
	return item
