#!/usr/bin/env python3
"""Convert an Overpass (OpenStreetMap) JSON export into lib/core/data/pois.dart.

Usage (from the repo root):
    python3 tools/osm_to_pois.py tools/data/osm_pois_alangilan.json lib/core/data/pois.dart

The Overpass query that produced tools/data/osm_pois_alangilan.json is in the
header of the generated Dart file. Re-run it on https://overpass-turbo.eu,
export "raw OSM data", save over the JSON and run this script again.

Data (c) OpenStreetMap contributors, available under the ODbL.
"""
import json
import math
import sys

OVERPASS_QUERY = """[out:json][timeout:60];
(
  nwr["shop"~"convenience|supermarket|laundry|dry_cleaning|bakery"](13.755,121.045,13.815,121.100);
  nwr["amenity"~"fast_food|restaurant|cafe|food_court|pharmacy|clinic|hospital|doctors|atm|bank|laundry|printing|marketplace|place_of_worship"](13.755,121.045,13.815,121.100);
  nwr["highway"="bus_stop"](13.755,121.045,13.815,121.100);
  nwr["public_transport"~"platform|stop_position"](13.755,121.045,13.815,121.100);
  nwr["amenity"="university"](13.755,121.045,13.815,121.100);
);
out center tags;"""

# Name used when an OSM place has no name/brand.
DEFAULT_NAMES = {
    "store": "Sari-sari store",
    "food": "Eatery",
    "laundry": "Laundry shop",
    "health": "Pharmacy / clinic",
    "bank": "Bank / ATM",
    "internet": "Internet cafe",
}

# Stops with the same name closer than this are one stop (e.g. 30 platforms
# of the Grand Terminal, or both sides of the highway).
STOP_MERGE_M = 150
# Other duplicates (same name + category) closer than this are merged.
DUP_MERGE_M = 40


def haversine(lat1, lon1, lat2, lon2):
    r = 6371000.0
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dp, dl = p2 - p1, math.radians(lon2 - lon1)
    a = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * r * math.asin(math.sqrt(a))


def categorize(tags):
    """OSM tags -> PoiCategory name, or None to skip."""
    amenity = tags.get("amenity", "")
    shop = tags.get("shop", "")

    if amenity == "university":
        name = tags.get("name", "")
        return "campus" if "Alangilan" in name else None
    if (
        tags.get("highway") == "bus_stop"
        or tags.get("public_transport") in ("platform", "stop_position")
    ):
        return "transport"
    if amenity in ("pharmacy", "clinic", "hospital"):
        return "health"
    if amenity in ("bank", "atm"):
        return "bank"
    if amenity in ("restaurant", "fast_food", "cafe", "food_court") or shop == "bakery":
        return "food"
    if amenity == "laundry" or shop in ("laundry", "dry_cleaning"):
        return "laundry"
    if shop in ("convenience", "supermarket") or amenity == "marketplace":
        return "store"
    if amenity in ("internet_cafe", "printing"):
        return "internet"
    # Skipped on purpose: place_of_worship (not a rent driver) and doctors
    # (individual practitioners' private offices, not destinations).
    return None


def load(path):
    elements = json.load(open(path, encoding="utf-8"))["elements"]
    pois = []
    for e in elements:
        tags = e.get("tags", {})
        category = categorize(tags)
        if category is None:
            continue
        if "lat" in e:
            lat, lon = e["lat"], e["lon"]
        elif "center" in e:
            lat, lon = e["center"]["lat"], e["center"]["lon"]
        else:
            continue
        name = (tags.get("name") or tags.get("brand") or "").split(";")[0].strip()
        if category == "transport" and not name:
            continue  # an unnamed platform is useless in a picker
        pois.append(
            {
                "name": name or DEFAULT_NAMES[category],
                "category": category,
                "lat": lat,
                "lon": lon,
                "osm": f"{e['type']}/{e['id']}",
                "named": bool(name),
            }
        )
    return pois


def merge(pois):
    """Merge same-name places that are really one place."""
    out = []
    for p in pois:
        limit = STOP_MERGE_M if p["category"] == "transport" else DUP_MERGE_M
        twin = None
        if p["named"]:
            for q in out:
                if (
                    q["category"] == p["category"]
                    and q["name"] == p["name"]
                    and haversine(q["lat"], q["lon"], p["lat"], p["lon"]) < limit
                ):
                    twin = q
                    break
        if twin is None:
            out.append(dict(p, n=1))
        else:  # running centroid
            n = twin["n"]
            twin["lat"] = (twin["lat"] * n + p["lat"]) / (n + 1)
            twin["lon"] = (twin["lon"] * n + p["lon"]) / (n + 1)
            twin["n"] = n + 1
    return out


def dart_string(s):
    return "'" + s.replace("\\", "\\\\").replace("'", "\\'").replace("$", "\\$") + "'"


def write_dart(pois, path):
    order = ["campus", "transport", "store", "food", "laundry", "health", "bank", "internet"]
    pois.sort(key=lambda p: (order.index(p["category"]), p["name"].lower(), p["lat"]))
    counts = {c: sum(1 for p in pois if p["category"] == c) for c in order}

    lines = [
        "// GENERATED by tools/osm_to_pois.py from tools/data/osm_pois_alangilan.json.",
        "// Do not edit by hand: change the script or the export and re-run it.",
        "//",
        "// Data (c) OpenStreetMap contributors, available under the Open Database",
        "// License (ODbL). Keep this attribution wherever the data is shown.",
        "//",
        "// Overpass query (https://overpass-turbo.eu):",
    ]
    lines += ["//   " + line for line in OVERPASS_QUERY.splitlines()]
    lines += [
        "//",
        "// " + ", ".join(f"{c}: {counts[c]}" for c in order) + f" (total {len(pois)})",
        "",
        "import 'package:dormease/core/models/poi_model.dart';",
        "",
        "/// Points of interest around BatStateU Alangilan, Golden Country Homes and",
        "/// Brgy. Alangilan (plus the city proper), from OpenStreetMap.",
        "const List<Poi> kPois = [",
    ]
    for p in pois:
        lines.append(
            f"  Poi(name: {dart_string(p['name'])}, "
            f"category: PoiCategory.{p['category']}, "
            f"latitude: {p['lat']:.7f}, longitude: {p['lon']:.7f}, "
            f"osmId: '{p['osm']}'),"
        )
    lines += ["];", ""]
    open(path, "w", encoding="utf-8").write("\n".join(lines))
    return counts


if __name__ == "__main__":
    src, dst = sys.argv[1], sys.argv[2]
    pois = merge(load(src))
    counts = write_dart(pois, dst)
    print(f"wrote {len(pois)} POIs to {dst}: {counts}")
