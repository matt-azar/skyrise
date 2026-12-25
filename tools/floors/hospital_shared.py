"""Things every area may put up: clocks, loudspeakers and enamel signs."""
from hospital_kit import *

KINDS = {
    # A clock on a wall, its middle at the origin. All of them agree.
    "hospital_clock": prop([cyl(.36, .05, 0, -.025, .025, STEEL, turn=FLAT), cyl(.33, .01, 0, -.005, .048, "#f2eee0 r0.5", turn=FLAT)], script="hospital/clock"),
    # An enamel sign on a wall: set text, and hand ("left", "right" or "") for a pointing hand.
    "hospital_sign": prop([], script="hospital/sign"),
    # A round loudspeaker for the ceiling or high on a wall. Calls come from the one nearest the player.
    "hospital_speaker": prop([cyl(.3, .05, 0, -.025, .025, ENAMEL, turn=FLAT), cyl(.22, .012, 0, -.006, .05, "#6e6a5e r0.8", turn=FLAT), cyl(.06, .02, 0, -.01, .058, ENAMEL, turn=FLAT)], script="hospital/speaker"),
}
PROPS = []
LIGHTS = []
VIEWS = [
    view("lobby", 0, 2.2, 180), view("lobby_back", 6.6, 8.2, 65), view("ward", -9.2, 6.2, 100), view("night", -9, 2.2, 75), view("children", 6, -9.6, -60),
    view("pharmacy", -5.8, 9.8, 225), view("xray", 8.8, 7.6, 225), view("film_room", 15.6, 8.4, 270), view("darkroom", 15.6, 13, 270), view("consulting", 8.8, 3.8, 290),
    view("lab", 8.8, -7, 270), view("surgery", 3.4, -7, 60), view("theater", -15, -4, 0), view("theater_east", -7.8, -6, 70), view("passage", 4.8, -6, 300),
]
