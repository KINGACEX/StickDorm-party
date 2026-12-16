extends RefCounted
class_name CharacterData

const ROSTER := [
    {
        "id": "pip",
        "name": "Pip",
        "title": "Clockwork Courier",
        "color": Color("#e7a83e"),
        "speed": 1.18,
        "weight": 0.78,
        "ability": "Quick dash"
    },
    {
        "id": "bramble",
        "name": "Bramble",
        "title": "Moss Golem",
        "color": Color("#6ca66a"),
        "speed": 0.82,
        "weight": 1.55,
        "ability": "Ground-pound push"
    },
    {
        "id": "zuzu",
        "name": "Zuzu",
        "title": "Static Sprite",
        "color": Color("#65d9ed"),
        "speed": 1.0,
        "weight": 1.0,
        "ability": "Electric pulse"
    },
    {
        "id": "mochi",
        "name": "Mochi",
        "title": "Ramen Critter",
        "color": Color("#f08b9b"),
        "speed": 1.0,
        "weight": 1.0,
        "ability": "Ladle deflect"
    }
]

static func get_character(index: int) -> Dictionary:
    return ROSTER[posmod(index, ROSTER.size())].duplicate(true)
