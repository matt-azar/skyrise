extends Prop
## Cranach's Christ and the twelve apostles, over the south seats. The left one is first.

const EACH := 0.8
const NAMES: Array[String] = [
	"Saint Peter, with the key.", "Saint Andrew, with the cross on which he died.", "Saint James the Greater, dressed as a pilgrim.", "Saint John the Evangelist, blessing a cup.",
	"Saint Philip, with a tall cross.", "Saint Bartholomew. The knife lies in front of him.", "Christ, with his hand raised in blessing.", "Saint Thomas, with a spear.",
	"Saint Matthew, with an open book.", "Saint James the Less, reading.", "Saint Simon, with a saw.", "Saint Jude, with a club.", "Saint Matthias, with an ax."]


func _ready() -> void:
	var said := [0]
	for i: int in NAMES.size():
		handle("Look at the woodcut", Vector3(0.44, 0.74, 0.05), Vector3((i - 6) * EACH, 1.86, 0.09), func(_player: Player) -> void:
			var more := " A woodcut after Lucas Cranach, printed about 1563." if said[0] == 0 else " The words below are from the Apostles’ Creed, in German." if i != 6 and said[0] == 1 else ""
			said[0] += 1
			Captions.say(self, NAMES[i] + more, 5.0))
