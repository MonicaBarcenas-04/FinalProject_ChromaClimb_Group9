extends Node

const COLORS := {
    "red": Color("#E63946"),
    "yellow": Color("#FFC93C"),
    "blue": Color("#2D6CDF"),
    "orange": Color("#FF8A3D"),
    "green": Color("#3DBE6B"),
    "purple": Color("#8E4DD6"),
    "brass": Color("#B08D57"),
    "charcoal": Color("#2A2630"),
    "lead": Color("#1E1B24"),
    "cream": Color("#FBF7EF"),
    "panel": Color("#0D0716"),
    "wall": Color("#6B5A45"),
    "locked": Color("#3A4666")
}

const SHAPES := {
    "red": "circle",
    "yellow": "triangle",
    "blue": "square",
    "orange": "circle",
    "green": "square",
    "purple": "triangle",
    "brass": "circle"
}

func get_color(key: String) -> Color:
    var normalized := key.to_lower()
    if COLORS.has(normalized):
        return COLORS[normalized]
    return Color.WHITE

func blend_key(a: String, b: String) -> String:
    var keys := [a.to_lower(), b.to_lower()]
    keys.sort()
    if keys == ["red", "yellow"]:
        return "orange"
    if keys == ["blue", "yellow"]:
        return "green"
    if keys == ["blue", "red"]:
        return "purple"
    return a.to_lower()

func shape_for(key: String) -> String:
    return SHAPES.get(key.to_lower(), "circle")
