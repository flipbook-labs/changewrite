return {
	package = {
		name = "changewrite",
		version = "0.17.2",
		dependencies = {
			png = { sourceKind = "path", source = "../png" },
			semver = { sourceKind = "path", source = "../semver" },
			truetype = { sourceKind = "path", source = "../truetype" },
			vector = { sourceKind = "path", source = "../vector" },
			["flipbook-batteries"] = {
				rev = "v0.14.0",
				sourceKind = "github",
				source = "https://github.com/flipbook-labs/flipbook-batteries",
			},
			batteries = {
				rev = "v1.0.1-nightly.20261219",
				sourceKind = "github",
				source = "https://github.com/luau-lang/lute",
				target = "batteries",
			},
		},
	},
}
