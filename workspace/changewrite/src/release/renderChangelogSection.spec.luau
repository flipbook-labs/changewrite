local path = require("@std/path")
local test = require("@std/test")

local renderChangelogSection = require("@root/release/renderChangelogSection")

test.suite("renderChangelogSection", function(suite)
	suite:case("indents an entry's body under its bullet as plain paragraphs", function(assert)
		local section = renderChangelogSection("0.4.0", {
			{
				bump = "minor",
				category = "Features",
				summary = "Add change partials.",
				body = "Each one is a file.\n\nSee the README.",
				flags = {},
				file = path.parse("Add change partials."),
			},
		}, { "Features" })

		assert.eq(
			section,
			table.concat({
				"## v0.4.0",
				"",
				"### Features",
				"",
				"- Add change partials.",
				"",
				"  Each one is a file.",
				"",
				"  See the README.",
			}, "\n")
		)
	end)

	suite:case("orders category headings from the configuration", function(assert)
		local section = renderChangelogSection("0.4.0", {
			{
				bump = "minor",
				category = "Features",
				summary = "Add change partials.",
				flags = {},
				file = path.parse("Add change partials."),
			},
			{
				bump = "patch",
				category = "Dependencies",
				summary = "Upgrade Lute.",
				flags = {},
				file = path.parse("Upgrade Lute."),
			},
		}, {
			"Features",
			"Fixes",
			"Changes",
			"Dependencies",
		})

		assert.eq(
			section,
			table.concat({
				"## v0.4.0",
				"",
				"### Features",
				"",
				"- Add change partials.",
				"",
				"### Dependencies",
				"",
				"- Upgrade Lute.",
			}, "\n")
		)
	end)

	suite:case("sorts unrestricted category headings", function(assert)
		local section = renderChangelogSection("0.4.0", {
			{
				bump = "minor",
				category = "Features",
				summary = "Add change partials.",
				flags = {},
				file = path.parse("Add change partials."),
			},
			{
				bump = "patch",
				category = "Dependencies",
				summary = "Upgrade Lute.",
				flags = {},
				file = path.parse("Upgrade Lute."),
			},
		})

		assert.eq(
			section,
			table.concat({
				"## v0.4.0",
				"",
				"### Dependencies",
				"",
				"- Upgrade Lute.",
				"",
				"### Features",
				"",
				"- Add change partials.",
			}, "\n")
		)
	end)

	suite:case("keeps multiple entries in the same category", function(assert)
		local section = renderChangelogSection("1.0.0", {
			{
				bump = "patch",
				category = "Changes",
				summary = "First.",
				flags = {},
				file = path.parse("First."),
			},
			{
				bump = "patch",
				category = "Changes",
				summary = "Second.",
				flags = {},
				file = path.parse("Second."),
			},
		})

		assert.eq(
			section,
			table.concat({
				"## v1.0.0",
				"",
				"### Changes",
				"",
				"- First.",
				"",
				"- Second.",
			}, "\n")
		)
	end)

	suite:case("indents multi-line bodies under the bullet", function(assert)
		local section = renderChangelogSection("1.0.0", {
			{
				bump = "minor",
				category = "Changes",
				summary = "First paragraph.\n\nSecond paragraph.",
				flags = {},
				file = path.parse("First paragraph.\n\nSecond paragraph."),
			},
		})

		assert.eq(
			section,
			table.concat({
				"## v1.0.0",
				"",
				"### Changes",
				"",
				"- First paragraph.",
				"",
				"  Second paragraph.",
			}, "\n")
		)
	end)

	suite:case("strips a leading v from the version", function(assert)
		local section = renderChangelogSection("v2.1.0", {
			{
				bump = "patch",
				category = "Changes",
				summary = "Hi.",
				flags = {},
				file = path.parse("Hi."),
			},
		})

		assert.eq(section:match("^## (%S+)"), "v2.1.0")
	end)

	suite:case("previews only the categories with focused entries, cutting the rest", function(assert)
		local section = renderChangelogSection("0.4.0", {
			{
				bump = "minor",
				category = "Features",
				summary = "Add one thing.",
				flags = {},
				file = path.parse("Add one thing."),
			},
			{
				bump = "minor",
				category = "Features",
				summary = "Add another thing.",
				flags = {},
				file = path.parse("Add another thing."),
			},
			{
				bump = "patch",
				category = "Fixes",
				summary = "Fix a crash.",
				body = "It happened on reload.",
				flags = {},
				file = path.parse("Fix a crash."),
			},
		}, { "Features", "Fixes" }, {
			[tostring(path.parse("Fix a crash."))] = true,
		})

		assert.eq(
			section,
			table.concat({
				"## v0.4.0",
				"",
				"…",
				"",
				"### Fixes",
				"",
				"- Fix a crash.",
				"",
				"  It happened on reload.",
			}, "\n")
		)
	end)
end)
