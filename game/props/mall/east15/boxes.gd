extends RefCounted
## The boxed toys and games of Tumblewick's: where their art is on the sheets,
## and what it says on the back.

const Kit := preload("res://game/props/mall/east15/kit.gd")

const GAMES: Array[Array] = [
	["Don't Wake the Janitor", "For 2 to 6 players. Take his keys without setting off the alarm clock."],
	["Escalator!", "For 2 to 4 players. Roll the die and move up or down."],
	["Lost Sock", "For 2 to 4 players. Match the pairs before the dryer stops."],
	["Merger", "For 3 to 6 players. Buy companies and join them together."],
	["Pigeon Tycoon", "For 2 to 5 players. 40 plastic crumbs included."],
	["Whose Turn Is It?", "For 2 to 8 players. The die decides who goes next."],
	["Hotel Panic", "For 2 to 6 players. Find a room for every guest."],
	["Guess My Floor", "For 2 players. Ask up to thirty questions."],
	["Octopus Tag", "For 4 to 8 players. Eight foam arms included."],
	["The Quiet Game", "For 2 or more players. The first to speak loses."],
	["Moon Golf", "For 1 to 4 players. Putter and nine craters included."],
	["Teapot Tempest", "For 2 to 4 players. Pour without spilling."],
	["Snakes", "For 2 to 4 players. The longest snake wins."],
	["Keeper of the Light", "For 1 player. Playing time: 45 minutes."],
	["Lemonade Dispute", "For 3 to 6 players. Take turns as the judge."],
	["1000 Pieces of Sky", "1000 pieces. The finished puzzle is 20 by 27 inches."],
]
const TOYS: Array[Array] = [
	["Robo-Butler", "Says six phrases. Takes two C batteries."],
	["Comet Cadet", "Press the badge to hear him count down."],
	["My First Elevator", "Two floors. The doors open and close."],
	["Tickle Yeti", "Laughs when tickled. Takes three AA batteries."],
	["Deep Bob", "A submarine for the bath. Adult supervision required."],
	["Dino Dentist", "32 removable teeth and a toothbrush."],
	["Glow Goo", "Glows for ten minutes. Keep away from carpet."],
	["Grand Top", "Spins for up to three minutes."],
	["Tiny Grand", "Eight keys. Song sheet included."],
	["Kite No. 9", "String sold separately."],
	["Little Mayor", "Comes with a ribbon and scissors."],
	["Bubble Baron", "Makes up to 200 bubbles a minute."],
	["Sleepy Whale", "Plays soft wave sounds. Shuts off after 30 minutes."],
	["Tin Racer", "Pull back and let go."],
	["Pocket Volcano", "Add baking soda and vinegar."],
	["Junior Locksmith", "Three locks and nine keys."],
	["Castle in a Box", "The drawbridge works. 24 figures included."],
	["Talking Cans", "Two cans and 30 feet of string."],
	["Star Scope", "Magnifies 40 times. Tripod included."],
	["Roll-Along Duck", "The wings flap when it is pulled along."],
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
