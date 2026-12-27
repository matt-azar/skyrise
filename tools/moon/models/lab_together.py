#!/usr/bin/env python3
"""Puts what never moves in the laboratory together, one model for each wall and one for the islands, so that
they are drawn in few calls. Run it after changing lab_furniture.py or lab_machines.py.

  python3 tools/moon/models/lab_together.py [NAME...] [--look]

Places are from the prop in tools/floors/moon_lab.py that shows the group, seen from its front.
"""
import bpy

import lab_furniture
import lab_machines
from lab_kit import *

# group: (model, node, x, y, z)
GROUPS = {
    "north": (("bench_sink", "Bench", -3.2, 0, 0), ("bench_middle", "Bench", 0, 0, 0), ("bench_east", "Bench", 2.9, 0, 0), ("shelves", "Shelves", -1.5, 1.42, -.33), ("shelves", "Shelves", 1.5, 1.42, -.33), ("hood", "Hood", 5.15, 0, -.07), ("cylinders", "Bottles", -5.4, 0, -.28)),
    "south": (("rack_tins", "Rack", -5.75, 0, -.02), ("case", "Case", -3.8, 0, .07), ("rack_books", "Rack", -1.7, 0, -.02), ("board", "Chest", 0, 0, 0), ("board", "Board", 0, 1.05, -.232), ("sample_bags", "Rail", 1.85, 0, -.25)),
    "west": (("dry", "Dry", 0, 0, 0), ("racks", "Racks", -1.6, 0, .05), ("receiver", "Receiver", -2.95, 0, .19), ("seismograph", "Desk", -4.45, 0, .19)),
    "east": (("drawers", "Frame", 0, 0, 0), ("locker", "Body", -1.1, 0, -.04), ("locker", "Body", -1.75, 0, -.04), ("centrifuge", "Body", -2.6, 0, .12), ("oven", "Body", -3.55, 0, .02)),
    "islands": (("gantry", "Gantry", 0, 0, 0), ("table", "Table", -2.35, 0, 1.2), ("bell", "Base", 1.3, 0, 1.2), ("chamber", "Body", 2.8, 0, 1.2), ("cabinet", "Cabinet", -2.85, 0, -1.2), ("plant", "Body", -1.15, 0, -1.2), ("spectrometer", "Spectrometer", 1.55, 0, -1.2), ("carousel", "Base", 3.35, 0, -1.2)),
}
SOURCES = {**lab_furniture.MODELS, **lab_machines.MODELS}


def together(name):
    made = []
    for model, node, x, y, z in GROUPS[name]:
        nodes = SOURCES[model]()[0]
        made += put(flat(nodes.pop(node)), (x, y, z))
        for thing in flat(list(nodes.values())): # Left standing there, it would darken this one.
            bpy.data.objects.remove(thing)
    return {name.capitalize(): made}, ((1.8, 2.2, 5), (0, .8, 0))


if __name__ == "__main__":
    groups = {name: (lambda name=name: together(name)) for name in GROUPS}
    main(groups, groups)
