"""The Arroyo Avenue corridor has no landmarks of its own drawn: this is what build_region.py asks a region for."""


def build(ctx):
    return {"landmarks": [], "drop": [], "recolour": {}, "styles": [], "skip": set(),
            "height_fix": lambda i, nm, c, h, part: h, "colour_fix": lambda i, nm, c, h, col: col}


def after_join(landmarks, roads, AREAS, inside, ctx=None):
    pass
