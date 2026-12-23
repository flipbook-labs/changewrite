local path = require("@std/path")
local test = require("@std/test")

local findConfigVersionTargets = require("@root/release/findConfigVersionTargets")
local types = require("@root/release/types")

type VersionConfig = types.VersionConfig

test.suite("findConfigVersionTargets", function(suite)
	suite:case("finds changewrite.luau as the version source", function(assert)
		local config: VersionConfig = {
			current = "1.0.0",
			source = { file = path.parse("changewrite.luau") },
			mirrors = { { file = path.parse("pkg.luau") } },
			unreleasedChangesDir = path.parse(".changes"),
		}

		assert.eq(#findConfigVersionTargets(config), 1)
	end)

	suite:case("finds changewrite.luau as a mirror", function(assert)
		local config: VersionConfig = {
			current = "1.0.0",
			source = { file = path.parse("wally.toml") },
			mirrors = { { file = path.parse("changewrite.luau") } },
			unreleasedChangesDir = path.parse(".changes"),
		}
		local targets = findConfigVersionTargets(config)

		assert.eq(#targets, 1)
		assert.eq(tostring(targets[1].file), "changewrite.luau")
	end)

	suite:case("skips a target with its own pattern", function(assert)
		local config: VersionConfig = {
			current = "1.0.0",
			source = { file = path.parse("changewrite.luau"), pattern = 'v = "(.-)"' },
			mirrors = {},
			unreleasedChangesDir = path.parse(".changes"),
		}

		assert.eq(#findConfigVersionTargets(config), 0)
	end)
end)
