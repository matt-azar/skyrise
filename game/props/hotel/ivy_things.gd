class_name HotelIvyThings
extends HotelStory
## Ivy's desk in 2405: a notebook of arcade scores and mazes, stacks of tokens,
## and one glove.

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
		Captions.say(self, "A left glove. The thumb is worn through."))
	begin_story()


## Her score on each machine, which is the one to beat downstairs.
static func boards() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for id: String in ["moth_hour", "blackout", "empty_avenue", "night_watch", "dead_orbit"]:
		var game := ArcadeMachines.make_game(id)
		game._setup()
		result.append({"title": game.title.capitalize(), "ivy": game.par})
		game.free()
	return result


func _pages() -> Dictionary:
	var rows: Array = []
	for board: Dictionary in boards():
		rows.append([board.title, str(board.ivy)])
	return {"name": "Ivy's notebook", "style": "plain", "paper": "ece6ce", "ink": "26304a", "accent": "26304a", "size": [0.17, 0.23], "pages": [
		[{"title": "SCORES", "points": 54}, {"line": true}, {"columns": rows}],
		[{"hand": "Maze 3. Keep a hand on the left wall.", "points": 46}, {"picture": "mazes.png", "cells": [3, 1], "cell": [0, 0], "at": [60, 210], "wide": 680}],
		[{"hand": "Maze 9. The lights go out halfway.", "points": 46}, {"picture": "mazes.png", "cells": [3, 1], "cell": [1, 0], "at": [60, 210], "wide": 680}],
		[{"hand": "The way to my room.", "points": 46}, {"picture": "mazes.png", "cells": [3, 1], "cell": [2, 0], "at": [60, 210], "wide": 680}],
		[{"hand": "To do:"}, {"hand": "Finish the game on the little set"}, {"hand": "Find the other glove"}, {"hand": "Pick up the cake"}],
	]}


func _take_token(by: Player) -> void:
	var held := Held.new(&"arcade_token", "Arcade token", Vector3(0.03, 0.005, 0.03))
	cylinder(0.02, 0.004, Vector3(0, 0.002, 0), "hotel_gold", held)
	words("TOKEN", 0.009, Vector3(0, 0.0045, 0), Color("5a3c10"), "bold", held).rotation.x = -PI / 2.0
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.1), Vector3(0.1, -0.1, -0.24))
	held.verb = "Flip"
	held.on_use = func(flipper: Player) -> void:
		Sounds.play(flipper, "gumball", Vector3(0, 1.5, 0), -24.0, 2.0)
		Captions.say(self, "Heads." if randf() < 0.5 else "Tails.")
	sound("click", Vector3(0.3, 0.8, -0.1), -18.0, 1.8)
	Hands.of(by).take(held)
