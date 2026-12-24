class_name HotelStrandAlbum
extends HotelStory
## Mrs. Strand's album: the same room, about once every ten years.

const CAPTIONS: Array[Array] = [
	["1934", "My first night. The room faces east, so it gets the sun in the morning."],
	["1941", "New curtains, for the blackout."],
	["1956", "New wallpaper. Mr. Pell took this one."],
	["1965", "The hotel painted the whole floor orange."],
	["1973", "I started another scarf in May."],
	["1988", "A new television came this week."],
	["1996", "The bellboy took this one."],
	["2004", "Two new buildings across the avenue."],
	["2015", "They took out the radiator and put in a heat pump."],
	["2024", "New curtains in March."],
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
