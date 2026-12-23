#!/usr/bin/env python3
"""Turns New York City open data into the small files the city is built from.

  tools/city/fetch.py [CACHE_DIR]

Writes data/city/buildings.json and data/city/streets.json. Run scripts/city
afterwards to rebuild the meshes. Downloads are kept in CACHE_DIR if given.

Sources (City of New York, NYC Open Data):
  Building footprints  https://data.cityofnewyork.us/d/5zhs-2jue
  Street centerlines   https://data.cityofnewyork.us/d/inkn-q76z

Plan coordinates are meters from the middle of Skyrise's lot. +x runs crosstown
to the east and +z downtown, so Manhattan's grid lines up with the tower.
"""
import json
import math
import sys
import tempfile
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
API = "https://data.cityofnewyork.us/resource/"
FOOT = 0.3048
LAT, LON = 40.7625, -73.9815
GRID = math.radians(28.9)  # Manhattan's streets are turned this far from north.
# The invented tower replaces the building on this lot on West 57th Street.
LOT_BIN = "1024903"
TOWER = (24.0, 19.0)  # Half size of the space kept clear.
NEAR = 2600
FAR = 9000
STREETS = 1700


def download(cache, name, dataset, where):
    path = cache / name
    if not path.exists():
        query = urllib.parse.urlencode({"$where": where, "$limit": 20000})
        with urllib.request.urlopen(f"{API}{dataset}.geojson?{query}", timeout=120) as reply:
            path.write_bytes(reply.read())
    return json.loads(path.read_text(encoding="utf-8"))["features"]


def plan(point):
    east = (point[0] - LON) * 111320 * math.cos(math.radians(LAT))
    north = (point[1] - LAT) * 110950
    c, s = math.cos(GRID), math.sin(GRID)
    return (east * c - north * s, -(east * s + north * c))


def simplify(points, tolerance):
    """Douglas-Peucker on an open line."""
    if len(points) < 3:
        return points
    (ax, az), (bx, bz) = points[0], points[-1]
    length = math.hypot(bx - ax, bz - az)
    worst, index = 0.0, 0
    for i, (x, z) in enumerate(points[1:-1], 1):
        away = (abs((bx - ax) * (az - z) - (ax - x) * (bz - az)) / length if length > 1e-6
                else math.hypot(x - ax, z - az))
        if away > worst:
            worst, index = away, i
    if worst <= tolerance:
        return [points[0], points[-1]]
    return simplify(points[: index + 1], tolerance)[:-1] + simplify(points[index:], tolerance)


def simplify_ring(ring, tolerance):
    ring = ring[:-1] if ring[0] == ring[-1] else ring
    # Split at the point farthest from the first, so both halves are open lines.
    far = max(range(len(ring)), key=lambda i: math.dist(ring[0], ring[i]))
    return simplify(ring[: far + 1], tolerance)[:-1] + simplify(ring[far:] + ring[:1], tolerance)[:-1]


def area(ring):
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(ring, ring[1:] + ring[:1])) / 2


def main():
    cache = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(tempfile.mkdtemp())
    circle = "within_circle(the_geom,{},{},{})"
    near = download(cache, "near.geojson", "5zhs-2jue", circle.format(LAT, LON, NEAR))
    far = download(cache, "far.geojson", "5zhs-2jue", circle.format(LAT, LON, FAR) + " AND height_roof>330")
    streets = download(cache, "streets.geojson", "inkn-q76z", circle.format(LAT, LON, NEAR))

    lot = next(f for f in near if f["properties"]["bin"] == LOT_BIN)
    corners = [plan(p) for p in lot["geometry"]["coordinates"][0][0]]
    origin = [(min(c[i] for c in corners) + max(c[i] for c in corners)) / 2 for i in (0, 1)]

    def local(point):
        x, z = plan(point)
        return (x - origin[0], z - origin[1])

    buildings, seen, removed = [], set(), []
    for feature in near + far:
        data = feature["properties"]
        height = float(data.get("height_roof") or 0) * FOOT
        if data["objectid"] in seen or not feature["geometry"] or height < 3:
            continue
        seen.add(data["objectid"])
        for polygon in feature["geometry"]["coordinates"]:
            ring = [local(p) for p in polygon[0]]
            middle = (sum(p[0] for p in ring) / len(ring), sum(p[1] for p in ring) / len(ring))
            distance = math.hypot(*middle)
            if any(abs(x) < TOWER[0] and abs(z) < TOWER[1] for x, z in ring) or data["bin"] == LOT_BIN:
                removed.append(data["bin"])
                continue
            tolerance = 0.3 if distance < 500 else 1.0 if distance < 1200 else 2.5
            ring = simplify_ring(ring, tolerance)
            if len(ring) < 3 or abs(area(ring)) < (12 if distance < 500 else 40):
                continue
            if area(ring) < 0:
                ring.reverse()
            buildings.append([int(data["bin"]), int(data.get("construction_year") or 0), round(height, 1),
                              [round(v * 10) for p in ring for v in p]])
    buildings.sort()

    lines = []
    for feature in streets:
        data = feature["properties"]
        if data.get("rw_type") not in ("1", "2", "3") or not feature["geometry"]:
            continue
        width = float(data.get("streetwidth") or data.get("street_width") or 30) * FOOT
        for line in feature["geometry"]["coordinates"]:
            points = simplify([local(p) for p in line], 0.5)
            if min(math.hypot(*p) for p in points) < STREETS:
                lines.append([data.get("full_street_name", "").strip(), round(width, 1),
                              [round(v * 10) for p in points for v in p]])
    lines.sort()

    out = ROOT / "data" / "city"
    out.mkdir(parents=True, exist_ok=True)
    note = "Made by tools/city/fetch.py from NYC Open Data. Points are decimeters from the tower: x, z, x, z."
    for name, key, rows in (("buildings", "buildings", buildings), ("streets", "streets", lines)):
        body = ",\n".join(json.dumps(row, separators=(",", ":")) for row in rows)
        (out / f"{name}.json").write_text(f'{{"about":{json.dumps(note)},\n"{key}":[\n{body}\n]}}\n', encoding="utf-8")
    print(f"{len(buildings)} buildings, {len(lines)} streets, removed for the tower: {removed}")


main()
