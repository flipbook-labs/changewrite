local path = require("@std/path")
local test = require("@std/test")

local notesTypes = require("@root/release/notes/types")
local renderRichChangelogSection = require("@root/release/notes/renderRichChangelogSection")
local types = require("@root/release/types")

type UnreleasedChange = types.UnreleasedChange

local REPO = "https://github.com/acme/widget"

-- Stand-in markup, so the expected layout stays readable. `renderChip` has its
-- own spec for the real markup.
local CHIPS: notesTypes.ChipMarkup = {
	["kind/docs"] = "[docs]",
	["kind/engine"] = "[engine]",
	["kind/ui"] = "[ui]",
	["flag/Breaking"] = "[breaking]",
	["flag/Deprecated"] = "[deprecated]",
	["flag/Security"] = "[security]",
}

-- The focus for a changelog preview of the entries with these summaries.
local function focusOn(...: string): types.Focus
	local focus: types.Focus = {}
	for _, summary in { ... } do
		focus[tostring(path.parse(summary))] = true
	end
	return focus
end

test.suite("renderRichChangelogSection", function(suite)
	suite:case("lays out a release from action to information", function(assert)
		local section = renderRichChangelogSection("2.0.0", {
			{
				bump = "patch",
				category = "Features",
				summary = "Remove the old loader.",
				body = "Call the new loader instead.",
				kind = "engine",
				flags = { "Breaking" },
				highlight = "A new loader",
				pr = 9,
				file = path.parse("Remove the old loader."),
			},
			{
				bump = "patch",
				category = "Features",
				summary = "Add an embedded runtime.",
				body = "It runs inside a live experience.",
				kind = "engine",
				flags = {},
				highlight = "Embedded runtime",
				pr = 5,
				file = path.parse("Add an embedded runtime."),
			},
			{
				bump = "patch",
				category = "Features",
				summary = "Add a docs page.",
				body = "It covers the embedded runtime.",
				kind = "docs",
				flags = {},
				pr = 6,
				file = path.parse("Add a docs page."),
			},
			{
				bump = "patch",
				category = "Fixes",
				summary = "Fix a crash on reload.",
				kind = "ui",
				flags = {},
				pr = 7,
				file = path.parse("Fix a crash on reload."),
			},
			{
				bump = "patch",
				category = "Internal",
				summary = "Restructure CI.",
				flags = {},
				pr = 3,
				file = path.parse("Restructure CI."),
			},
		}, {
			categories = { "Features", "Fixes", "Internal" },
			collapsed = { "Internal" },
			summary = {
				file = path.parse("release.md"),
				tldr = "Flipbook now runs outside Studio.",
			},
			repositoryUrl = REPO,
			chips = CHIPS,
		})

		assert.eq(
			section,
			table.concat({
				"## v2.0.0",
				"",
				"> [!WARNING]",
				"> Action required: this release has breaking changes. Each one under [Breaking changes](#breaking-changes) says what changed.",
				"",
				"Flipbook now runs outside Studio.",
				"",
				"Breaking 1 · Features 2 · Fixes 1 · Internal 1",
				"",
				"### Breaking changes",
				"",
				"[engine] [breaking] **A new loader**",
				"",
				`Remove the old loader. ([#9]({REPO}/pull/9))`,
				"",
				"Call the new loader instead.",
				"",
				"### Highlights",
				"",
				"> [engine] [breaking] **A new loader**",
				">",
				"> See [Breaking changes](#breaking-changes).",
				"",
				"> [engine] **Embedded runtime**",
				">",
				`> Add an embedded runtime. ([#5]({REPO}/pull/5))`,
				">",
				"> It runs inside a live experience.",
				"",
				"### Features",
				"",
				`[engine] Embedded runtime ([#5]({REPO}/pull/5))`,
				"",
				`[docs] Add a docs page. ([#6]({REPO}/pull/6))`,
				"",
				"<details>",
				"<summary>Details</summary>",
				"",
				"It covers the embedded runtime.",
				"",
				"</details>",
				"",
				"### Fixes",
				"",
				`[ui] Fix a crash on reload. ([#7]({REPO}/pull/7))`,
				"",
				"### Internal",
				"",
				`- Restructure CI. ([#3]({REPO}/pull/3))`,
			}, "\n")
		)
	end)

	suite:case("shows a collapsed category's first entries and folds the rest under a toggle", function(assert)
		local entries: { UnreleasedChange } = {}
		for index = 1, 7 do
			local change: UnreleasedChange = {
				bump = "patch",
				category = "Internal",
				summary = `Chore {index}.`,
				kind = "docs",
				flags = {},
				pr = index,
				file = path.parse(`Chore {index}.`),
			}
			table.insert(entries, change)
		end

		local section = renderRichChangelogSection("1.0.1", entries, {
			categories = { "Internal" },
			collapsed = { "Internal" },
			collapsedVisible = 5,
			chips = CHIPS,
		})

		assert.eq(
			section,
			table.concat({
				"## v1.0.1",
				"",
				"Internal 7",
				"",
				"### Internal",
				"",
				"[docs] Chore 1. (#1)",
				"",
				"[docs] Chore 2. (#2)",
				"",
				"[docs] Chore 3. (#3)",
				"",
				"[docs] Chore 4. (#4)",
				"",
				"[docs] Chore 5. (#5)",
				"",
				"<details>",
				"<summary>See 2 more</summary>",
				"",
				"[docs] Chore 6. (#6)",
				"",
				"[docs] Chore 7. (#7)",
				"",
				"</details>",
			}, "\n")
		)
	end)

	suite:case("leaves out the toggle when a collapsed category fits in its visible count", function(assert)
		local entries: { UnreleasedChange } = {}
		for index = 1, 5 do
			local change: UnreleasedChange = {
				bump = "patch",
				category = "Internal",
				summary = `Chore {index}.`,
				flags = {},
				file = path.parse(`Chore {index}.`),
			}
			table.insert(entries, change)
		end

		local section = renderRichChangelogSection("1.0.1", entries, {
			collapsed = { "Internal" },
			collapsedVisible = 5,
		})

		assert.neq(section:find("- Chore 5.", 1, true), nil)
		assert.eq(section:find("<details>", 1, true), nil)
	end)

	suite:case("folds every entry of a collapsed category when none are visible", function(assert)
		local section = renderRichChangelogSection("1.0.1", {
			{
				bump = "patch",
				category = "Internal",
				summary = "Chore 1.",
				flags = {},
				file = path.parse("Chore 1."),
			},
			{
				bump = "patch",
				category = "Internal",
				summary = "Chore 2.",
				flags = {},
				file = path.parse("Chore 2."),
			},
		}, {
			collapsed = { "Internal" },
			collapsedVisible = 0,
		})

		assert.neq(
			section:find(
				"### Internal\n\n<details>\n<summary>See all 2</summary>\n\n- Chore 1.\n\n- Chore 2.\n\n</details>",
				1,
				true
			),
			nil
		)
	end)

	suite:case("shows every entry of a collapsed category when the count is math.huge", function(assert)
		local entries: { UnreleasedChange } = {}
		for index = 1, 20 do
			local change: UnreleasedChange = {
				bump = "patch",
				category = "Internal",
				summary = `Chore {index}.`,
				flags = {},
				file = path.parse(`Chore {index}.`),
			}
			table.insert(entries, change)
		end

		local section = renderRichChangelogSection("1.0.1", entries, {
			collapsed = { "Internal" },
			collapsedVisible = math.huge,
		})

		assert.neq(section:find("- Chore 20.", 1, true), nil)
		assert.eq(section:find("<details>", 1, true), nil)
	end)

	suite:case("renders no banner when the release needs no action", function(assert)
		local section = renderRichChangelogSection("1.1.0", {
			{
				bump = "patch",
				category = "Changes",
				summary = "Add a thing.",
				kind = "engine",
				flags = {},
				file = path.parse("Add a thing."),
			},
		}, {
			collapsed = {},
			chips = CHIPS,
		})

		assert.eq(
			section,
			table.concat({
				"## v1.1.0",
				"",
				"Changes 1",
				"",
				"### Changes",
				"",
				"[engine] Add a thing.",
			}, "\n")
		)
	end)

	suite:case("recommends updating when an entry is flagged as a security fix", function(assert)
		local section = renderRichChangelogSection("1.0.1", {
			{
				bump = "patch",
				category = "Changes",
				summary = "Escape story names.",
				kind = "ui",
				flags = { "Security" },
				file = path.parse("Escape story names."),
			},
		}, {
			collapsed = {},
			chips = CHIPS,
		})

		assert.eq(section:find("> [!IMPORTANT]\n> Update recommended", 1, true) ~= nil, true)
		assert.eq(section:find("[!WARNING]", 1, true), nil)
	end)

	suite:case("builds the TL;DR from highlight titles when there is no summary", function(assert)
		local section = renderRichChangelogSection("1.2.0", {
			{
				bump = "patch",
				category = "Changes",
				summary = "One.",
				flags = {},
				highlight = "Alpha",
				file = path.parse("One."),
			},
			{
				bump = "patch",
				category = "Changes",
				summary = "Two.",
				flags = {},
				highlight = "Beta",
				file = path.parse("Two."),
			},
			{
				bump = "patch",
				category = "Changes",
				summary = "Three.",
				flags = {},
				highlight = "Gamma",
				file = path.parse("Three."),
			},
		}, {
			collapsed = {},
		})

		assert.eq(section:find("\n\nHighlights: Alpha, Beta, and Gamma.\n\n", 1, true) ~= nil, true)
	end)

	suite:case("keeps a category's entries in the order given, whatever their kind", function(assert)
		local section = renderRichChangelogSection("1.0.0", {
			{
				bump = "patch",
				category = "Changes",
				summary = "Plain.",
				flags = {},
				file = path.parse("Plain."),
			},
			{
				bump = "patch",
				category = "Changes",
				summary = "Engine.",
				kind = "engine",
				flags = {},
				file = path.parse("Engine."),
			},
			{
				bump = "patch",
				category = "Changes",
				summary = "Docs.",
				kind = "docs",
				flags = {},
				file = path.parse("Docs."),
			},
		}, {
			collapsed = {},
			chips = CHIPS,
		})

		local plainAt = section:find("Plain.", 1, true) :: number
		local engineAt = section:find("Engine.", 1, true) :: number
		local docsAt = section:find("Docs.", 1, true) :: number
		assert.eq(plainAt < engineAt, true)
		assert.eq(engineAt < docsAt, true)
	end)

	suite:case("names the command to run when a chip hasn't been generated", function(assert)
		local success, err = pcall(function()
			return renderRichChangelogSection("1.0.0", {
				{
					bump = "patch",
					category = "Changes",
					summary = "Add a thing.",
					kind = "engine",
					flags = {},
					file = path.parse("Add a thing."),
				},
			}, {
				collapsed = {},
			})
		end)

		assert.eq(success, false)
		assert.neq(tostring(err):find("changewrite generate", 1, true), nil)
	end)

	suite:case("links a pull request by number when the repository is unknown", function(assert)
		local section = renderRichChangelogSection("1.0.0", {
			{
				bump = "patch",
				category = "Changes",
				summary = "Fix it.",
				flags = {},
				pr = 12,
				file = path.parse("Fix it."),
			},
		}, {
			collapsed = {},
		})

		assert.eq(section:find("- Fix it. (#12)", 1, true) ~= nil, true)
	end)

	suite:case("keeps a bullet on an entry with no chips, with its body collapsed under it", function(assert)
		local section = renderRichChangelogSection("1.0.0", {
			{
				bump = "patch",
				category = "Changes",
				summary = "Fix it.",
				body = "Details here.",
				flags = {},
				pr = 12,
				file = path.parse("Fix it."),
			},
		}, {
			collapsed = {},
		})

		assert.neq(
			section:find(
				"- Fix it. (#12)\n\n  <details>\n  <summary>Details</summary>\n\n  Details here.\n\n  </details>",
				1,
				true
			),
			nil
		)
	end)

	suite:case("keeps a heading in an entry body from ending the release", function(assert)
		local section = renderRichChangelogSection("1.0.0", {
			{
				bump = "patch",
				category = "Changes",
				summary = "Add a new API.",
				body = "## Migration\n\nCall the new one.",
				kind = "engine",
				flags = {},
				highlight = "A new API",
				file = path.parse("Add a new API."),
			},
		}, {
			collapsed = {},
			chips = CHIPS,
			summary = {
				file = path.parse("release.md"),
				tldr = "A big one.\n\n## Why",
			},
		})

		assert.eq(section:find("\n## ", 1, true), nil)
		assert.neq(section:find("> #### Migration", 1, true), nil)
		assert.neq(section:find("#### Why", 1, true), nil)
	end)

	suite:case("previews a breaking entry with the banner, the stats line, and its section", function(assert)
		local section = renderRichChangelogSection("2.0.0", {
			{
				bump = "major",
				category = "Features",
				summary = "Remove the old loader.",
				body = "Call the new loader instead.",
				kind = "engine",
				flags = { "Breaking" },
				pr = 9,
				file = path.parse("Remove the old loader."),
			},
			{
				bump = "patch",
				category = "Fixes",
				summary = "Fix a crash on reload.",
				kind = "ui",
				flags = {},
				pr = 7,
				file = path.parse("Fix a crash on reload."),
			},
			{
				bump = "patch",
				category = "Internal",
				summary = "Restructure CI.",
				flags = {},
				pr = 3,
				file = path.parse("Restructure CI."),
			},
		}, {
			categories = { "Features", "Fixes", "Internal" },
			collapsed = { "Internal" },
			repositoryUrl = REPO,
			chips = CHIPS,
			focus = focusOn("Remove the old loader."),
		})

		assert.eq(
			section,
			table.concat({
				"## v2.0.0",
				"",
				"> [!WARNING]",
				"> Action required: this release has breaking changes. Each one under [Breaking changes](#breaking-changes) says what changed.",
				"",
				"Breaking 1 · Fixes 1 · Internal 1",
				"",
				"### Breaking changes",
				"",
				`[engine] [breaking] Remove the old loader. ([#9]({REPO}/pull/9))`,
				"",
				"Call the new loader instead.",
				"",
				"…",
			}, "\n")
		)
	end)

	suite:case("cuts a category down to the focused entry and one neighbor on each side", function(assert)
		local entries: { UnreleasedChange } = {
			{
				bump = "minor",
				category = "Features",
				summary = "Add a thing.",
				flags = {},
				file = path.parse("Add a thing."),
			},
		}
		for index = 1, 5 do
			local change: UnreleasedChange = {
				bump = "patch",
				category = "Fixes",
				summary = `Fix {index}.`,
				flags = {},
				file = path.parse(`Fix {index}.`),
			}
			table.insert(entries, change)
		end

		local section = renderRichChangelogSection("1.0.1", entries, {
			categories = { "Features", "Fixes" },
			collapsed = {},
			focus = focusOn("Fix 3."),
		})

		assert.eq(
			section,
			table.concat({
				"## v1.0.1",
				"",
				"Features 1 · Fixes 5",
				"",
				"…",
				"",
				"### Fixes",
				"",
				"…",
				"",
				"- Fix 2.",
				"",
				"- Fix 3.",
				"",
				"- Fix 4.",
				"",
				"…",
			}, "\n")
		)
	end)

	suite:case("keeps a collapsed category's toggle and full count when the focused entry is folded", function(assert)
		local entries: { UnreleasedChange } = {}
		for index = 1, 5 do
			local change: UnreleasedChange = {
				bump = "patch",
				category = "Internal",
				summary = `Chore {index}.`,
				flags = {},
				file = path.parse(`Chore {index}.`),
			}
			table.insert(entries, change)
		end

		local section = renderRichChangelogSection("1.0.1", entries, {
			categories = { "Internal" },
			collapsed = { "Internal" },
			collapsedVisible = 2,
			focus = focusOn("Chore 5."),
		})

		assert.eq(
			section,
			table.concat({
				"## v1.0.1",
				"",
				"Internal 5",
				"",
				"### Internal",
				"",
				"…",
				"",
				"<details>",
				"<summary>See 3 more</summary>",
				"",
				"…",
				"",
				"- Chore 4.",
				"",
				"- Chore 5.",
				"",
				"</details>",
			}, "\n")
		)
	end)

	suite:case("cuts a collapsed category's folded entries when the focused entry is visible", function(assert)
		local entries: { UnreleasedChange } = {}
		for index = 1, 5 do
			local change: UnreleasedChange = {
				bump = "patch",
				category = "Internal",
				summary = `Chore {index}.`,
				flags = {},
				file = path.parse(`Chore {index}.`),
			}
			table.insert(entries, change)
		end

		local section = renderRichChangelogSection("1.0.1", entries, {
			categories = { "Internal" },
			collapsed = { "Internal" },
			collapsedVisible = 2,
			focus = focusOn("Chore 1."),
		})

		assert.strContains(
			section,
			table.concat({
				"### Internal",
				"",
				"- Chore 1.",
				"",
				"- Chore 2.",
				"",
				"<details>",
				"<summary>See 3 more</summary>",
				"",
				"…",
				"",
				"</details>",
			}, "\n")
		)
	end)

	suite:case("shows the TL;DR built from highlights when a focused entry is highlighted", function(assert)
		local section = renderRichChangelogSection("1.2.0", {
			{
				bump = "minor",
				category = "Changes",
				summary = "One.",
				highlight = "Alpha",
				flags = {},
				file = path.parse("One."),
			},
			{
				bump = "minor",
				category = "Changes",
				summary = "Two.",
				highlight = "Beta",
				flags = {},
				file = path.parse("Two."),
			},
		}, {
			collapsed = {},
			focus = focusOn("One."),
		})

		assert.strContains(section, "## v1.2.0\n\nHighlights: Alpha and Beta.\n\nChanges 2\n\n### Highlights")
	end)

	suite:case("cuts a hand-written TL;DR and a banner no focused entry calls for", function(assert)
		local section = renderRichChangelogSection("2.0.0", {
			{
				bump = "major",
				category = "Changes",
				summary = "Remove the old loader.",
				flags = { "Breaking" },
				file = path.parse("Remove the old loader."),
			},
			{
				bump = "minor",
				category = "Changes",
				summary = "Add a thing.",
				highlight = "A thing",
				flags = {},
				file = path.parse("Add a thing."),
			},
		}, {
			collapsed = {},
			summary = {
				file = path.parse("release.md"),
				tldr = "A big release.",
			},
			chips = CHIPS,
			focus = focusOn("Add a thing."),
		})

		assert.strContains(section, "## v2.0.0\n\n…\n\nBreaking 1 · Changes 1\n\n…\n\n### Highlights")
		assert.eq(section:find("A big release.", 1, true), nil)
		assert.eq(section:find("[!WARNING]", 1, true), nil)
	end)
end)
