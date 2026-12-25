class_name GreenhousePlantLabels
## What the Society wrote on the plant labels: the common name, a short name for
## watering, the Latin and a few remarks.

const LABELS: Dictionary[String, Array] = {
	"boston_fern": ["Boston fern", "fern", "Nephrolepis exaltata", "It was found in a shipment of ferns to Boston in 1894.", "Mist it in dry weather."],
	"maidenhair": ["Maidenhair fern", "fern", "Adiantum capillus-veneris", "Keep the soil damp at all times.", "Water runs off its leaves."],
	"birdsnest_fern": ["Bird's-nest fern", "fern", "Asplenium nidus", "In the wild it grows on trees.", "Water the soil and not the middle."],
	"tree_fern": ["Soft tree fern", "tree fern", "Dicksonia antarctica", "It grows about an inch a year.", "From southeastern Australia."],
	"ghost_fern": ["Ghost fern", "fern", "Athyrium niponicum", "The silver color is strongest in spring.", "From eastern Asia."],
	"monstera": ["Swiss cheese plant", "monstera", "Monstera deliciosa", "The holes form as the leaves get older.", "From the forests of Mexico."],
	"calathea": ["Rattlesnake plant", "calathea", "Goeppertia insignis", "The leaves fold up at night.", "From Brazil."],
	"hosta": ["Plantain lily", "hosta", "Hosta undulata", "Check under the leaves for slugs.", "It grows well in shade."],
	"philodendron": ["Blushing philodendron", "philodendron", "Philodendron erubescens", "New leaves are red and turn green.", "It climbs trees in the wild."],
	"banana": ["Dwarf banana", "banana", "Musa acuminata", "It has no wood, so it is not a tree.", "Each stem fruits once."],
	"bird_of_paradise": ["Bird of paradise", "bird of paradise", "Strelitzia reginae", "From South Africa.", "Each bud holds several flowers."],
	"anthurium": ["Flamingo flower", "anthurium", "Anthurium andraeanum", "The red part is a leaf. The flowers are on the spike.", "From Colombia."],
	"bromeliad": ["Urn plant", "bromeliad", "Aechmea fasciata", "Pour the water into the middle.", "It flowers once and leaves new shoots."],
	"croton": ["Joseph's coat", "croton", "Codiaeum variegatum", "The leaves turn redder in strong light.", "The sap can irritate the skin."],
	"moth_orchid": ["Moth orchid", "orchid", "Phalaenopsis amabilis", "A flower can last for three months.", "Do not water the crown."],
	"slipper_orchid": ["Slipper orchid", "orchid", "Paphiopedilum insigne", "The pouch traps insects for a moment.", "From the hills of northeastern India."],
	"begonia": ["Polka dot begonia", "begonia", "Begonia maculata", "The leaves are red underneath.", "Do not wet the leaves."],
	"hydrangea": ["Mophead hydrangea", "hydrangea", "Hydrangea macrophylla", "The flowers are blue in acid soil.", "It needs a lot of water."],
	"foxglove": ["Foxglove", "foxglove", "Digitalis purpurea", "All parts are poisonous.", "It flowers in its second year."],
	"lily": ["Turk's cap lily", "lily", "Lilium martagon", "The pollen stains cloth.", "The petals curl back."],
	"iris": ["Bearded iris", "iris", "Iris germanica", "Plant the roots near the surface.", "It flowers in May and June."],
	"papyrus": ["Paper reed", "papyrus", "Cyperus papyrus", "Paper was made from its stems in Egypt.", "Keep it standing in water."],
	"grass": ["Tufted hair grass", "grass", "Deschampsia cespitosa", "It grows in tufts.", "Please keep off the bed."],
	"moss": ["Haircap moss", "moss", "Polytrichum commune", "It grows best on acid soil.", "It has no roots."],
	"liverwort": ["Umbrella liverwort", "liverwort", "Marchantia polymorpha", "The small umbrellas carry its spores.", "It grows on wet stone."],
	"barrel_cactus": ["Golden barrel cactus", "cactus", "Echinocactus grusonii", "From Mexico. It can live for a century.", "Always wear gloves."],
	"column_cactus": ["Torch cactus", "cactus", "Echinopsis spachiana", "The flowers open at night and last one day.", "From Argentina."],
	"prickly_pear": ["Prickly pear", "prickly pear", "Opuntia ficus-indica", "The fruit can be eaten once it is peeled.", "The small spines are hard to remove."],
	"agave": ["Century plant", "agave", "Agave americana", "It flowers once, after ten to thirty years.", "The leaf tips are sharp."],
	"aloe": ["Torch aloe", "aloe", "Aloe arborescens", "The sap was used on burns.", "It flowers in winter."],
	"echeveria": ["Hen and chicks", "echeveria", "Echeveria elegans", "New rosettes grow around the old one.", "The pale coating protects it from the sun."],
	"euphorbia": ["Candelabra spurge", "euphorbia", "Euphorbia ingens", "It is not a cactus.", "The sap is harmful to the eyes."],
	"living_stones": ["Living stones", "stones", "Lithops karasmontana", "They look like pebbles, so animals leave them.", "Water them only in the fall."],
	"air_plant": ["Air plant", "air plant", "Tillandsia ionantha", "It takes in water through its leaves.", "Mist it three times a week."],
	"pitcher_plant": ["Trumpet pitcher", "pitcher plant", "Sarracenia flava", "Insects fall into the tube and are digested.", "From the southeastern United States."],
	"pothos": ["Devil's ivy", "pothos", "Epipremnum aureum", "It is hard to kill.", "It is not related to true ivy."],
	"spider_plant": ["Spider plant", "spider plant", "Chlorophytum comosum", "The young plants can be cut off and potted.", "From southern Africa."],
	"jasmine": ["Poet's jasmine", "jasmine", "Jasminum officinale", "The scent is strongest in the evening.", "Cut it back after it flowers."],
	"dusty_miller": ["Dusty miller", "dusty miller", "Jacobaea maritima", "Fine white hairs give it its color.", "It needs full sun."],
	"lambs_ear": ["Lamb's ear", "lamb's ear", "Stachys byzantina", "The leaves are covered in soft hair.", "You may touch the leaves."],
	"gentian": ["Spring gentian", "gentian", "Gentiana verna", "It grows high in the Alps.", "It needs cold winters."],
	"saxifrage": ["Rock foil", "saxifrage", "Saxifraga paniculata", "It grows in cracks in the rock.", "Lime forms along the edges of the leaves."],
}


static func title(kind: String) -> String:
	return LABELS[kind][0]


## What to call it when watering: "fern".
static func short(kind: String) -> String:
	return LABELS[kind][1]


## The whole label, in two lines.
static func text(kind: String, number: int) -> String:
	var words: Array = LABELS[kind]
	var remark: String = words[3 + posmod(number, words.size() - 3)]
	return "%s. %s.\n%s" % [words[0], words[2], remark]
