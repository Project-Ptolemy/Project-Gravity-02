-- Map-wide scenes: they span the whole map, stay above ground and never jump.
-- The checks live in server_shapes.lua; each part runs side by side with the others.
-- lune run tools/test_luau.luau tests/map_shapes.lua
MAP_SHAPES = "scenes"
assert(loadfile("tests/server_shapes.lua"))()
