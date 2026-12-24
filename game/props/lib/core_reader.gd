class_name LibReader
extends CanvasLayer
## The open book before the reader's eyes. This is only a stand-in until the real one lands.


static func open(player: Player, id: String) -> LibReader:
	Captions.say(player, "You open %s." % LibBooks.entry(id, player).get("title", "it"), 2.0)
	return null
