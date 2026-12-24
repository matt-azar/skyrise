class_name HotelStrandAlbum
extends HotelStory
## Mrs. Strand's album: the same room, once every ten years.

const CAPTIONS: Array[Array] = [
	["1934", "My first night. They gave me the room with the good light. Biscuit is on the sill."],
	["1941", "New curtains, for the blackout. Biscuit does not care for them."],
	["1956", "The bellboy took this. Biscuit is asleep on the bed."],
	["1965", "Orange. I said nothing. Biscuit is behind the chair."],
	["1973", "They asked how long I am staying. I said I am nearly done."],
	["1988", "Biscuit is on my lap here. You can see how the wool is flattened."],
	["1996", "The bellboy's grandson took this one. He asked who Biscuit was."],
	["2004", "They have built such a lot out there. In here it is about the same."],
	["2015", "Nobody has come up with the bill. Biscuit is by the bowl."],
	["2024", "Somebody was in the room when this was taken. I hope they come back."],
]


func _ready() -> void:
	var pages: Array = [[{"gap": 180}, {"title": "My Room", "center": true, "points": 84}, {"line": true}, {"hand": "E. Strand", "center": true, "points": 60}]]
	for i: int in CAPTIONS.size():
		pages.append([{"title": CAPTIONS[i][0], "points": 46}, {"gap": 480}, {"hand": CAPTIONS[i][1], "points": 48},
				{"picture": "album.jpg", "cells": [5, 2], "cell": [i % 5, i / 5], "at": [64, 140], "wide": 672}])
	var album := HotelStoryPaper.of({"name": "the album", "style": "letter", "paper": "d9cdb2", "size": [0.25, 0.27], "pages": pages})
	album.title = "Mrs. Strand's album"
	album.position = Vector3(0, 0.775, 0.06)
	album.rotation.y = 0.08
	add_child(album)
	begin_story()
