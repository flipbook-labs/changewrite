local path = require("@std/path")
local test = require("@std/test")

local sortByAddedAt = require("@root/release/notes/sortByAddedAt")
local types = require("@root/release/types")

type UnreleasedChange = types.UnreleasedChange

local ENTRY_A: UnreleasedChange = {
	bump = "patch",
	category = "Changes",
	summary = "a",
	flags = {},
	file = path.parse("a.luau"),
}

local ENTRY_B: UnreleasedChange = {
	bump = "patch",
	category = "Changes",
	summary = "b",
	flags = {},
	file = path.parse("b.luau"),
}

local ENTRY_C: UnreleasedChange = {
	bump = "patch",
	category = "Changes",
	summary = "c",
	flags = {},
	file = path.parse("c.luau"),
}

local function bodies(entries: { UnreleasedChange }): string
	local names: { string } = {}
	for _, change in entries do
		table.insert(names, change.summary)
	end
	return table.concat(names, ",")
end

test.suite("sortByAddedAt", function(suite)
	suite:case("orders entries by when they merged, oldest first", function(assert)
		assert.eq(
			bodies(sortByAddedAt({ ENTRY_A, ENTRY_B, ENTRY_C }, {
				[ENTRY_A] = 30,
				[ENTRY_B] = 10,
				[ENTRY_C] = 20,
			})),
			"b,c,a"
		)
	end)

	suite:case("puts uncommitted entries last, in their original order", function(assert)
		assert.eq(bodies(sortByAddedAt({ ENTRY_A, ENTRY_B, ENTRY_C }, { [ENTRY_B] = 10 })), "b,a,c")
	end)

	suite:case("keeps the original order for entries that merged together", function(assert)
		assert.eq(
			bodies(sortByAddedAt({ ENTRY_A, ENTRY_B, ENTRY_C }, {
				[ENTRY_A] = 10,
				[ENTRY_B] = 5,
				[ENTRY_C] = 10,
			})),
			"b,a,c"
		)
	end)
end)
