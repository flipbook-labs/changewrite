local path = require("@std/path")
local test = require("@std/test")

local parseEntryFiles = require("@root/release/parseEntryFiles")

local VALID = [[
return {
	bump = "patch",
	summary = "Fix a thing.",
}
]]

test.suite("parseEntryFiles", function(suite)
	suite:case("reports every invalid entry and still parses the valid ones", function(assert)
		local result = parseEntryFiles({
			{ file = path.parse(".changes/a.luau"), source = "return {}" },
			{ file = path.parse(".changes/b.luau"), source = VALID },
			{
				file = path.parse(".changes/c.luau"),
				source = 'return { bump = "huge", summary = "Too big." }',
			},
		})

		assert.eq(#result.changes, 1)
		assert.eq(tostring(result.changes[1].file), ".changes/b.luau")
		assert.eq(#result.problems, 2)
		assert.eq(tostring(result.problems[1].file), ".changes/a.luau")
		assert.eq(tostring(result.problems[2].file), ".changes/c.luau")
	end)

	suite:case("drops Changewrite's own file and line from each problem", function(assert)
		local result = parseEntryFiles({
			{ file = path.parse(".changes/a.luau"), source = "return {}" },
		})

		assert.eq(result.problems[1].problem, "Unreleased change has no summary")
	end)

	suite:case("keeps the entry's own line number in a syntax error", function(assert)
		local result = parseEntryFiles({
			{ file = path.parse(".changes/a.luau"), source = "return {\n\tbump = ,\n}" },
		})

		assert.strContains(result.problems[1].problem, "Unreleased change is not valid Luau")
		assert.strContains(result.problems[1].problem, ":2:")
	end)

	suite:case("sorts changes and problems by file name", function(assert)
		local result = parseEntryFiles({
			{ file = path.parse(".changes/d.luau"), source = VALID },
			{ file = path.parse(".changes/c.luau"), source = "return {}" },
			{ file = path.parse(".changes/b.luau"), source = VALID },
			{ file = path.parse(".changes/a.luau"), source = "return {}" },
		})

		assert.eq(tostring(result.changes[1].file), ".changes/b.luau")
		assert.eq(tostring(result.changes[2].file), ".changes/d.luau")
		assert.eq(tostring(result.problems[1].file), ".changes/a.luau")
		assert.eq(tostring(result.problems[2].file), ".changes/c.luau")
	end)
end)
