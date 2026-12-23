local CodeQuality = require("@lpm/code-quality@v0.11.0")
local FlipbookBatteries = require("@lpm/flipbook-batteries@v0.14.0")

local run = FlipbookBatteries.run

run("stylua", { "-c", "workspace", ".lute" })

CodeQuality.lint({ "workspace", ".lute" })

run("luau-lsp", {
	"analyze",
	"--settings=./.vscode/settings.json",
	"workspace/changewrite/src",
	"workspace/png",
	"workspace/semver",
	"workspace/truetype",
	"workspace/vector",
})
