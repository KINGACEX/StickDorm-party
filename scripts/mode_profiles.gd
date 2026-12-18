extends RefCounted
class_name ModeProfiles
## Single source of truth for minigame identity and pacing.
## Every mode declares its own objective, duration, accent colour and ruleset.
## The main controller reads these values instead of scattering magic numbers.

const PROFILES := [
    {
        "name": "CRUMBLING ROOFTOP",
        "duration": 70.0,
        "objective": "KEEP MOVING - THE FLOOR IS FALLING",
        "accent": Color("#a77cff"),
        "elimination": "fall",
        "style": "survival"
    },
    {
        "name": "METEOR CATCH",
        "duration": 45.0,
        "objective": "CATCH STARS - AVOID MAGMA",
        "accent": Color("#9b8bff"),
        "elimination": "score",
        "style": "collect"
    },
    {
        "name": "HOT POTATO CROWN",
        "duration": 75.0,
        "objective": "HOLD THE CROWN - MIND THE FUSE",
        "accent": Color("#ff8bd0"),
        "elimination": "fuse",
        "style": "chase"
    },
    {
        "name": "BUMPER RING PUSH",
        "duration": 60.0,
        "objective": "STAY INSIDE THE SHRINKING RING",
        "accent": Color("#c5f18a"),
        "elimination": "ring",
        "style": "survival"
    },
    {
        "name": "RELAY CRATE RUSH",
        "duration": 60.0,
        "objective": "CARRY THE CRATE TO YOUR COLOUR",
        "accent": Color("#6fd2a8"),
        "elimination": "score",
        "style": "collect"
    },
    {
        "name": "RICOCHET DODGE",
        "duration": 50.0,
        "objective": "DODGE THE BOUNCING DISCS",
        "accent": Color("#ff987b"),
        "elimination": "hits",
        "style": "dodge"
    },
    {
        "name": "COLOR PAD FREEZE",
        "duration": 48.0,
        "objective": "STAND ON THE CALLED COLOUR",
        "accent": Color("#8deaff"),
        "elimination": "misses",
        "style": "memory"
    },
    {
        "name": "GHOST TAG",
        "duration": 65.0,
        "objective": "RUNNERS ESCAPE - GHOSTS HUNT",
        "accent": Color("#ff8bd0"),
        "elimination": "infect",
        "style": "chase"
    },
    {
        "name": "LASER SWEEPER HOP",
        "duration": 60.0,
        "objective": "HOP OVER THE SWEEPING BEAM",
        "accent": Color("#ff987b"),
        "elimination": "hits",
        "style": "dodge"
    },
    {
        "name": "GEM HOARD SCRAMBLE",
        "duration": 60.0,
        "objective": "GOLD GEMS ARE WORTH 3 POINTS",
        "accent": Color("#9b8bff"),
        "elimination": "score",
        "style": "collect"
    },
    {
        "name": "GHOST LANTERN TAG",
        "duration": 60.0,
        "objective": "HOLD THE LANTERN TO SCORE",
        "accent": Color("#ff8bd0"),
        "elimination": "timer",
        "style": "chase"
    },
    {
        "name": "WALL BOUNCE VOLLEY",
        "duration": 75.0,
        "objective": "FIRST TO 5 - RETURN THE ORB",
        "accent": Color("#ffd36e"),
        "elimination": "score",
        "style": "duel"
    },
    {
        "name": "SHOCKWAVE STAND-OFF",
        "duration": 60.0,
        "objective": "FIRST TO 3 RING-OUTS",
        "accent": Color("#ff987b"),
        "elimination": "score",
        "style": "duel"
    },
    {
        "name": "MIRROR TUG",
        "duration": 75.0,
        "objective": "PUSH THE CORE TO YOUR GOAL",
        "accent": Color("#ffd36e"),
        "elimination": "score",
        "style": "duel"
    },
    {
        "name": "TWIN SWITCH SPRINT",
        "duration": 75.0,
        "objective": "REACH 5 SWITCHES FIRST",
        "accent": Color("#ffd36e"),
        "elimination": "score",
        "style": "duel"
    }
]

static func profile(mode_index: int) -> Dictionary:
    if mode_index < 0 or mode_index >= PROFILES.size():
        return PROFILES[0]
    return PROFILES[mode_index]

static func duration(mode_index: int) -> float:
    return float(profile(mode_index).duration)

static func objective(mode_index: int) -> String:
    return str(profile(mode_index).objective)

static func accent(mode_index: int) -> Color:
    return profile(mode_index).accent

static func display_name(mode_index: int) -> String:
    return str(profile(mode_index).name)