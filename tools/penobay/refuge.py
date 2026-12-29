"""Sinners Refuge, in east/north metres: the houses, the green, the Kettles and the fence
over the bridge. SPOILERS (docs/upper-lakes.md). upper_places.py calls place().
"""
CENTRE = (6110,9640)


def place(prop, marker, land):
    # Somewhere to rest, and where the fallen of this country wake.
    marker("font",6110,9652,"SinnersRefugeFont",0,{"raised_basin":True})
