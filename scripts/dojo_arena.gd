extends Node3D

# Grand Dojo Hall — 2nd Versus Arena for 1v1, 2v2, and 3v3 battles!
# Uses the enclosed traditional wooden Japanese Dojo Hall (hardwood planks, glowing Shoji lattice walls,
# cedar columns with warm lantern sconces, overhead timber beams & open twilight doorway).

func _ready() -> void:
	DojoHall.build(self)
