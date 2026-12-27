# Cloud Pier

Levels 35 to 38, floor id `amusement_park`: a seaside amusement pier built inside the tower, 35 floors above any sea. It is **run down but every ride still works**. Matt asked for exactly that, so nothing here is broken in a way that stops the player, and nothing looks new.

## Look

A pier from the 1920s, last painted around 1961 and left to the damp ever since. Peeling boards in cream, teal and coral. Rust through painted iron. Stained striped awnings with scallops, some torn or hanging by one corner. A painted night-sky ceiling with leaks and bare plaster. Bleached planks. Warm bulbs, a fifth of them dead and a few flickering. Blue dusk outside the windows. Rides creak, squeal, stick and hum before they run, and then run well.

- Use the materials and helpers in `tools/floors/pier_kit.py` (`WALL`, `RUSTY`, `CANVAS`, `booth`, `fence`, `gate`, `sign`, `string`), and no bright or glossy colors. Add wear by hand too: a missing slat, a repair in the wrong color, a strip of tape, a leaning sign.
- The textured materials are fixed to the world, so on anything that moves they would slide. Moving parts use `CAR` (`pier_car_teal` and so on) or flat paint.
- In scripts: `PierBulbs` for bulbs that chase, `PierSign` for painted signs. Fonts: `sign`, `sign_light`, `deco`, `round`, `script`.
- Real lamps cost speed. A ride may have two or three `lamp`s without shadows. Everything else glows only, or is a light in the floor's data, which gets baked.

## Story (never required, never explained)

- Cloud Pier opened May 30, 1924, and closed "for the winter" after Labor Day, September 4, 1961. The notice on the ticket booth still says it reopens in the spring.
- The owner was Odell Marchbanks, who hated the seaside and loved piers. Staff: Dolores Finch sold tickets and counted heads. Wendell Oake kept the rides running. Mrs. Abernathy ran the lost children's room. Leo Pruitt called the midway games.
- On the last night the turnstile counted 2,214 people in and 2,213 out.
- The lost children's book lists every child by season. A girl named Ivy, seven, appears in six of the seasons between 1924 and 1960. The bumper cars' height board has the same name once, among others. Nothing else on the floor mentions her, and nothing points to her.
- Wendell came back every spring to oil the rides. His notes on the machines are dated up to 1987.
- At most one strange thing in an area, found as a plain fact and never remarked on: car 9's bar is down, one tea is still warm, the girl in the yellow coat stands in a different moon scene on each trip. Nothing watches the player, moves where it can be seen or plays by itself.
- Showmen's patter and posters may be loud and corny. Everything else follows `docs/writing.md`.

## Using it

- Rides are free. Each ride ends with `Pier.punch(self, "carousel")` (ids are in `Pier.CARD`), which punches the rider's card.
- Games are free. They pay with `Pier.pay(self, "ring_toss", 4)`: a fair try earns 1 to 3 tickets, a good one 5 to 8, perfection 10 to 15. Prizes cost 5 to 100.
- A ride's seat is a `PierSeat`: the part to use stays at the gate, the rider's eyes go along in the car, and they can look around. Leaving at any moment is always possible.
- Everything with an obvious use works. Benches and chairs can be sat on.

## Plan

Coordinates are `[x, z]`, storeys are 4 m apart, and the plan repeats on every storey. Three ride wells and a slide well go through all four. The ceiling is 3.75 m on 35 to 37 and 5.2 m on 38, so a well is 17.2 m high.

| Place | Rectangle [west, north, east, south] |
|---|---|
| Elevator core | -8, -5, 8, 1.3 (opening at x 0, z 1.3) |
| Coaster well | -19.85, -14.85, -10.4, 14.85 |
| Carousel well | -5.6, 3.9, 5.6, 13.1 |
| Wheel well | 15, -1.2, 19.85, 13.2 |
| Slide well | 9.5, -14.4, 15.9, -8 |
| Stairs | 8.15, -4.9, 10.05, 1.3 (feet at z 1.3, arriving at z -4.9) |
| North room | -8, -15, 8, -5, with a way in from both sides at z -8.4 (2.6 m wide, 1.6 on level 37) |
| Back room | 16.2, -15, 20, -5, door at z -6.4. Open on level 38 |

Keep 1.3 m or more clear in front of the elevator, all round the stairs, and along every walk: x -10.2 to -8.2 beside the coaster well, z 1.5 to 3.8 in front of the carousel, and round the wells.

| Area | What it holds | Where |
|---|---|---|
| `coaster` | The Nor'easter, a wooden coaster | Coaster well, station on 35 |
| `wheel` | Skyline Wheel, Lighthouse Slide | Wheel well, slide well |
| `carousel` | Grand Carousel and band organ, Captive Airships | Carousel well; airships board on 37 |
| `bumpers` | Bumper cars, Tea Party cups | North rooms of 36 and 38 |
| `moon` | A Trip to the Moon, a boat ride | North room of 35 |
| `throwing` | Milk bottles, ring toss, balloon darts, shooting gallery, high striker | 36, and the striker on 35 |
| `rolling` | Roll-a-ball, water race, duck pond, whack-a-gull, coin pusher, claw, tickets and prizes | West side of 36, east side of 37 |
| `fun_house` | Topsy-Turvy House, and a hall of bent mirrors | North room and west side of 37 |
| `food` | Cotton candy, popcorn, hot dogs, lemonade and soda. Above, a garden with tables, candy apples, taffy and a bandstand | East side of 35, southeast of 38 |
| `play` | Flea circus, electric eel, target kite | West side of 36, 37 and 38 |
| `story` | Ticket booth and turnstiles, lost children's room, workshop, office, telescopes, fortune teller and penny machines, posters, damage and litter | All over |

## Changing an area

- `tools/floors/pier_<area>.py` makes the area's props and says where they stand. `tools/floors/amusement_park.py` puts the whole floor together from them. Edit the Python, not the JSON.
- Ids on the floor start with the area's name, and kinds of prop with `pier_<area>_`. Scripts are `game/props/pier/<area>_*.gd` with classes `Pier<Area>...`. Words are in `data/documents/pier_<area>.json` and `data/voices/pier_<area>.json`, sounds in `tools/audio/pier_<area>.py`, tests in `tests/test_pier_<area>.gd`.
