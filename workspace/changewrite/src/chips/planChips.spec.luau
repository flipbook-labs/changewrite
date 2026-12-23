local test = require("@std/test")

local planChips = require("@root/chips/planChips")
local types = require("@root/chips/types")

type ChipStyle = types.ChipStyle

local ENGINE: ChipStyle = {
	group = "kind",
	name = "engine",
	text = "Engine",
	colorMode = {
		light = { color = "#7c5cff" },
		dark = { color = "#7c5cff" },
	},
}

test.suite("planChips", function(suite)
	suite:case("names each chip's files after its group and name", function(assert)
		local chip = planChips({ ENGINE })[1]

		assert.eq(chip.key, "kind/engine")
		assert.eq(chip.files.light, "kind-engine-light.svg")
		assert.eq(chip.files.dark, "kind-engine-dark.svg")
		assert.eq(chip.files.fallback, "kind-engine-light.png")
	end)

	suite:case("keeps a chip's filenames when it's restyled", function(assert)
		local first = planChips({ ENGINE })[1]
		local restyled = planChips({
			{
				group = "kind",
				name = "engine",
				text = "Runtime",
				colorMode = {
					light = { color = "#2da44e" },
					dark = { color = "#2da44e" },
				},
			},
		})[1]

		assert.eq(restyled.files.light, first.files.light)
		assert.eq(restyled.files.fallback, first.files.fallback)
	end)

	suite:case("names the files in lowercase and keys the chip by its name", function(assert)
		local chip = planChips({
			{
				group = "kind",
				name = "CLI",
				text = "CLI",
				colorMode = {
					light = { color = "#1f883d" },
					dark = { color = "#1f883d" },
				},
			},
		})[1]

		assert.eq(chip.key, "kind/CLI")
		assert.eq(chip.files.light, "kind-cli-light.svg")
		assert.eq(chip.files.fallback, "kind-cli-light.png")
		assert.eq(chip.spec.name, "kind-cli")
	end)
end)
