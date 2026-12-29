class_name Homes
extends RefCounted
## Every house on the street: who lives there, what they have built for Santa, and where the furniture stands.

const LIST := [
	{"who": "Mia", "paper": "teal", "plan": "a", "flip": false, "kids": ["mia"], "nests": [Vector2(2.3, 3.2)], "gifts": 3,
		"traps": [["mousetrap", Vector2(7.2, 1.15), -14.0]], "hold": 12.0, "pace": 0.85, "drift": 5.5},
	{"who": "Leo and Yuki", "paper": "ochre", "plan": "b", "flip": true, "kids": ["leo", "yuki"], "nests": [Vector2(9.3, 3.7), Vector2(1.2, 1.3)], "gifts": 4,
		"traps": [["glove", Vector2(6.7, 3.6), -90.0], ["mousetrap", Vector2(7.5, 0.6), 12.0]], "hold": 10.0, "pace": 0.92, "drift": 5.0},
	{"who": "Nils", "paper": "plum", "plan": "c", "flip": false, "kids": ["nils", "mia"], "nests": [Vector2(2.3, 3.2), Vector2(1.4, 0.2)], "gifts": 4,
		"traps": [["train", Vector2(6.75, 0.35), 0.0], ["marbles", Vector2(5.4, 2.9), 0.0]], "hold": 9.0, "pace": 0.95, "drift": 4.6},
	{"who": "Ada", "paper": "navy", "plan": "a", "flip": true, "dark": true, "kids": ["ada", "leo"], "nests": [Vector2(2.3, 3.2), Vector2(1.4, 0.6)], "gifts": 4,
		"traps": [["mousetrap", Vector2(7.6, 1.7), 20.0], ["glove", Vector2(6.0, 4.1), -90.0]], "hold": 9.0, "pace": 0.95, "drift": 4.6},
	{"who": "Grandma", "paper": "sage", "plan": "c", "flip": true, "kids": ["grandma", "mia", "leo", "nils"], "nests": [Vector2(5.0, 3.6), Vector2(2.3, 3.2), Vector2(1.4, 0.2), Vector2(4.6, 1.0)], "gifts": 5,
		"traps": [["train", Vector2(6.75, 0.35), 0.0], ["mousetrap", Vector2(5.0, 2.6), 8.0], ["marbles", Vector2(9.4, 3.3), 0.0]], "hold": 9.0, "pace": 0.92, "drift": 5.0},
]

## Furniture. box is half the width and depth on the floor, or r for something round. No size: you can walk over it.
const PLANS := {
	"a": [
		{"id": "rug", "at": Vector2(2.9, 0.15)}, {"id": "table", "at": Vector2(2.9, 0.3), "turn": 20.0, "r": 0.52, "tall": 0.5},
		{"id": "sofa", "at": Vector2(0.72, 0.45), "turn": 90.0, "box": Vector2(0.52, 1.16), "tall": 1.0, "soft": true, "bed": true},
		{"id": "armchair", "at": Vector2(4.95, 0.35), "turn": -62.0, "r": 0.48, "tall": 1.0, "soft": true},
		{"id": "lamp", "at": Vector2(0.55, -1.65), "r": 0.2, "tall": 2.0}, {"id": "bookcase", "at": Vector2(8.45, -2.78), "box": Vector2(0.78, 0.22), "tall": 2.4},
		{"id": "tent", "at": Vector2(1.15, 3.35), "turn": 62.0, "r": 0.8, "tall": 2.0, "soft": true, "bed": true}, {"id": "sideboard", "at": Vector2(11.68, 3.95), "turn": -90.0, "box": Vector2(0.3, 0.9), "tall": 0.9},
		{"id": "pyramid", "at": Vector2(11.68, 4.45), "y": 0.83}, {"id": "horse", "at": Vector2(9.7, 4.3), "turn": -52.0, "r": 0.36, "tall": 0.9},
		{"id": "doormat", "at": Vector2(11.45, 2.15), "turn": 90.0, "size": 0.8}, {"id": "boots", "at": Vector2(11.45, 0.95), "turn": -70.0}, {"id": "basket", "at": Vector2(4.35, 1.35), "r": 0.24, "tall": 0.4, "soft": true},
		{"id": "arch", "at": Vector2(6.1, -2.78), "y": 0.915}],
	"b": [
		{"id": "rug", "at": Vector2(2.9, 0.1)}, {"id": "table", "at": Vector2(2.9, 0.15), "turn": 70.0, "r": 0.52, "tall": 0.5},
		{"id": "sofa", "at": Vector2(3.0, 1.95), "turn": 180.0, "box": Vector2(1.16, 0.5), "tall": 1.0, "soft": true, "bed": true},
		{"id": "armchair", "at": Vector2(0.85, 0.1), "turn": 64.0, "r": 0.48, "tall": 1.0, "soft": true}, {"id": "lamp", "at": Vector2(0.55, -1.5), "r": 0.2, "tall": 2.0},
		{"id": "bookcase", "at": Vector2(8.45, -2.78), "box": Vector2(0.78, 0.22), "tall": 2.4}, {"id": "sideboard", "at": Vector2(0.32, 3.5), "turn": 90.0, "box": Vector2(0.3, 0.9), "tall": 0.9},
		{"id": "pyramid", "at": Vector2(0.34, 3.05), "y": 0.83}, {"id": "tent", "at": Vector2(10.75, 3.95), "turn": -66.0, "r": 0.8, "tall": 2.0, "soft": true, "bed": true},
		{"id": "horse", "at": Vector2(8.45, 4.35), "turn": -34.0, "r": 0.36, "tall": 0.9}, {"id": "doormat", "at": Vector2(11.45, 2.15), "turn": 90.0, "size": 0.8}, {"id": "boots", "at": Vector2(11.45, 0.95), "turn": -70.0},
		{"id": "basket", "at": Vector2(5.0, 0.55), "r": 0.24, "tall": 0.4, "soft": true}, {"id": "arch", "at": Vector2(6.1, -2.78), "y": 0.915}],
	"c": [
		{"id": "rug", "at": Vector2(2.7, 0.15), "size": 0.92}, {"id": "table", "at": Vector2(2.6, 0.45), "turn": 40.0, "r": 0.52, "tall": 0.5},
		{"id": "sofa", "at": Vector2(0.72, 0.35), "turn": 90.0, "box": Vector2(0.52, 1.16), "tall": 1.0, "soft": true, "bed": true},
		{"id": "armchair", "at": Vector2(4.6, -0.15), "turn": -58.0, "r": 0.48, "tall": 1.0, "soft": true}, {"id": "lamp", "at": Vector2(0.55, -1.7), "r": 0.2, "tall": 2.0},
		{"id": "tent", "at": Vector2(1.15, 3.35), "turn": 62.0, "r": 0.8, "tall": 2.0, "soft": true, "bed": true}, {"id": "bookcase", "at": Vector2(8.45, -2.78), "box": Vector2(0.78, 0.22), "tall": 2.4},
		{"id": "sideboard", "at": Vector2(11.68, 3.95), "turn": -90.0, "box": Vector2(0.3, 0.9), "tall": 0.9}, {"id": "pyramid", "at": Vector2(11.68, 4.45), "y": 0.83},
		{"id": "horse", "at": Vector2(7.7, 4.35), "turn": -42.0, "r": 0.36, "tall": 0.9}, {"id": "doormat", "at": Vector2(11.55, 2.2), "turn": 90.0, "size": 0.7}, {"id": "arch", "at": Vector2(6.1, -2.78), "y": 0.915}],
}
const TREE := {"a": Vector2(10.45, -1.35), "b": Vector2(10.45, -1.35), "c": Vector2(9.05, -0.4)}
## New covers for the same furniture.
const COVERS := {
	"teal": {}, "ochre": {"sofa": "4f7a72", "sofa_dark": "35564f", "chair": "a7503a", "chair_dark": "7c3827", "curtain": "e9dcc0", "tent_b": "6f9ea0"},
	"plum": {"sofa": "c9a268", "sofa_dark": "98713c", "chair": "5b8a86", "chair_dark": "3f6664", "curtain": "e8c9a0", "tent_b": "8fae7c"},
	"navy": {"sofa": "a65f48", "sofa_dark": "7b4231", "chair": "d9b25c", "chair_dark": "a88439", "curtain": "cfd8e6", "tent_b": "c98a8f"},
	"sage": {"sofa": "a8768c", "sofa_dark": "7c5266", "chair": "e0c08a", "chair_dark": "b08f58", "curtain": "f0e4cc", "tent_b": "d98e5a"},
}
const COLOURS := {"mia": "7fb8ea", "leo": "7fd0a8", "nils": "f0bf4e", "yuki": "f09bb0", "ada": "b9a6ea", "grandma": "c98ad0"}

## After the last house the street starts again, with everything shuffled.
static func get_home(n: int) -> Dictionary:
	if n < LIST.size():
		return LIST[n].duplicate(true)
	var r := RandomNumberGenerator.new()
	r.seed = n * 7919
	var h: Dictionary = LIST[1 + r.randi() % 4].duplicate(true)
	h.flip = r.randf() < 0.5
	h.paper = ["teal", "ochre", "plum", "navy", "sage"][r.randi() % 5]
	var names := ["mia", "leo", "nils", "yuki", "ada"]
	for i in h.kids.size():
		if h.kids[i] != "grandma":
			var k: String = names[r.randi() % names.size()]
			names.erase(k)
			h.kids[i] = k
	h.who = "No. %d" % (n + 1)
	h.pace = minf(1.25, h.pace + 0.04 * (n - LIST.size() + 1))
	h.gifts = 4 + r.randi() % 2
	return h

## Turns the plan into a mirror image of itself.
static func flipped(p: Vector2, flip: bool) -> Vector2:
	return Vector2(12.0 - p.x, p.y) if flip else p
