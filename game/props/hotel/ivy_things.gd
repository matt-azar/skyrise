class_name HotelIvyThings
extends HotelStory
## Ivy's desk in 2405: a notebook that keeps up with the arcade, stacks of
## tokens, and one glove.

const MACHINES := "device_used:12/"

var _book: HotelStoryPaper
var _stacks: Array[MeshInstance3D] = []


func _ready() -> void:
	_book = HotelStoryPaper.of(_pages())
	_book.position = Vector3(-0.08, 0.782, 0.05)
	_book.rotation.y = -0.1
	add_child(_book)
	await FloorManager.breathe(self)
	for i: int in 12: # Stacks of ten, all but the last.
		var tall := 10 if i < 11 else 7
		_stacks.append(cylinder(0.0135, tall * 0.004, Vector3(0.27 + (i % 4) * 0.036, 0.76 + tall * 0.002, -0.14 + (i / 4) * 0.036), "hotel_gold"))
		await FloorManager.breathe(self)
	handle("Take a token", Vector3(0.17, 0.07, 0.14), Vector3(0.324, 0.79, -0.1), _take_token)
	handle("Look at the glove", Vector3(0.14, 0.06, 0.2), Vector3(0.33, 0.785, 0.13), func(_by: Player) -> void:
		sound("click", Vector3(0.3, 0.8, 0.1), -26.0, 0.6)
		Captions.say(self, "A left glove. The thumb is worn through from a fire button."))
	begin_story()


func _entered(_visit: bool) -> void:
	_book.rewrite(_pages())


## The scores as they stand, read from the player's own save.
static func boards() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var kept := Save.section("stations")
	for id: String in ["moth_hour", "blackout", "empty_avenue", "night_watch", "dead_orbit"]:
		var game := ArcadeMachines.make_game(id)
		game._setup()
		var best := 0
		for key: String in kept:
			if key.begins_with("12/") and key.to_snake_case().contains(id) and kept[key] is Array and not (kept[key] as Array).is_empty():
				best = maxi(best, int((kept[key] as Array)[0]))
		result.append({"title": game.title.capitalize(), "ivy": game.par, "you": best})
		game.free()
	return result


func _pages() -> Dictionary:
	var rows := [["", "Mine", "The other one"]]
	var beaten := ""
	for board: Dictionary in boards():
		rows.append([board.title, str(board.ivy), str(board.you) if int(board.you) > 0 else "-"])
		if int(board.you) > int(board.ivy):
			beaten = board.title
	var news := "Nobody else has been playing. I would have heard." if rows.all(func(row: Array) -> bool: return row[2] == "-" or row[0] == "") \
			else ("They beat me at %s. Good. It was getting quiet." % beaten if not beaten.is_empty() else "Somebody else is playing now. They hold the stick too tight.")
	return {"name": "Ivy's notebook", "style": "plain", "paper": "ece6ce", "ink": "26304a", "accent": "26304a", "size": [0.17, 0.23], "pages": [
		[{"title": "SCORES", "points": 54}, {"line": true}, {"columns": rows}, {"gap": 16}, {"hand": news}],
		[{"hand": "Third maze. Left hand on the wall, always.", "points": 46}, {"picture": "mazes.png", "cells": [3, 1], "cell": [0, 0], "at": [60, 210], "wide": 680}],
		[{"hand": "Ninth maze. The lights go out here. Count the steps.", "points": 46}, {"picture": "mazes.png", "cells": [3, 1], "cell": [1, 0], "at": [60, 210], "wide": 680}],
		[{"hand": "This one is not on a machine.", "points": 46}, {"picture": "mazes.png", "cells": [3, 1], "cell": [2, 0], "at": [60, 210], "wide": 680}],
		[{"hand": "Things I still have to do:"}, {"hand": "Finish the one on the little set"}, {"hand": "Find the other glove"}, {"hand": "Pick up my cake"}, {"gap": 40}, {"hand": "Turn nine", "points": 50}],
	]}


func _take_token(by: Player) -> void:
	var held := Held.new(&"arcade_token", "Arcade token", Vector3(0.03, 0.005, 0.03))
	cylinder(0.02, 0.004, Vector3(0, 0.002, 0), "hotel_gold", held)
	words("IVY", 0.012, Vector3(0, 0.0045, 0), Color("5a3c10"), "bold", held).rotation.x = -PI / 2.0
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.1), Vector3(0.1, -0.1, -0.24))
	held.verb = "Flip"
	held.on_use = func(flipper: Player) -> void:
		Sounds.play(flipper, "gumball", Vector3(0, 1.5, 0), -24.0, 2.0)
		Captions.say(self, "Heads. It has the same face on both sides.")
	sound("click", Vector3(0.3, 0.8, -0.1), -18.0, 1.8)
	Hands.of(by).take(held)
