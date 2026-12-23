local test = require("@std/test")

local rasterizePath = require("./rasterizePath")
local types = require("./types")

type Path = types.Path

local UNIT_SQUARE: Path = {
	{ op = "M", x = 0, y = 0 },
	{ op = "L", x = 1, y = 0 },
	{ op = "L", x = 1, y = 1 },
	{ op = "L", x = 0, y = 1 },
	{ op = "Z" },
}

test.suite("rasterizePath", function(suite)
	suite:case("fully covers pixels inside a shape and leaves the rest empty", function(assert)
		local coverage = rasterizePath(UNIT_SQUARE, 2, 1, 1)

		assert.eq(coverage[1], 1)
		assert.eq(coverage[2], 0)
	end)

	suite:case("partly covers a pixel a shape only partly overlaps", function(assert)
		local halfSquare: Path = {
			{ op = "M", x = 0, y = 0 },
			{ op = "L", x = 0.5, y = 0 },
			{ op = "L", x = 0.5, y = 1 },
			{ op = "L", x = 0, y = 1 },
			{ op = "Z" },
		}
		local coverage = rasterizePath(halfSquare, 1, 1, 1)

		assert.eq(coverage[1], 0.5)
	end)

	suite:case("scales the path to the image", function(assert)
		local coverage = rasterizePath(UNIT_SQUARE, 2, 2, 2)

		assert.eq(coverage[1], 1)
		assert.eq(coverage[4], 1)
	end)

	suite:case("leaves a hole where an inner contour runs the other way", function(assert)
		-- Outer 3x3 square clockwise, with the middle pixel cut out counterclockwise.
		local path: Path = {
			{ op = "M", x = 0, y = 0 },
			{ op = "L", x = 3, y = 0 },
			{ op = "L", x = 3, y = 3 },
			{ op = "L", x = 0, y = 3 },
			{ op = "Z" },
			{ op = "M", x = 1, y = 1 },
			{ op = "L", x = 1, y = 2 },
			{ op = "L", x = 2, y = 2 },
			{ op = "L", x = 2, y = 1 },
			{ op = "Z" },
		}

		local coverage = rasterizePath(path, 3, 3, 1)

		assert.eq(coverage[5], 0)
		assert.eq(coverage[1], 1)
	end)
end)
