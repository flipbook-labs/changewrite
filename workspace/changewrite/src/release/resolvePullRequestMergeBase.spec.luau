local fs = require("@std/fs")
local path = require("@std/path")
local process = require("@std/process")
local system = require("@std/system")
local test = require("@std/test")

local chomp = require("@root/chomp")
local resolvePullRequestMergeBase = require("@root/release/resolvePullRequestMergeBase")

local function git(cwd: string, args: { string }): string
	local command = { "git" }
	for _, arg in args do
		table.insert(command, arg)
	end
	local result = process.run(command, { cwd = cwd })
	assert(result.ok, `git {table.concat(args, " ")} failed: {result.stderr}`)
	return chomp(result.stdout)
end

local function createRepo(): string
	local dir = path.format(path.join(system.tmpdir(), `changewrite-merge-base-{os.time()}-{math.random(1, 1e9)}`))
	fs.createDirectory(dir, { makeParents = true })
	git(dir, { "init", "-b", "main" })
	git(dir, { "config", "user.email", "test@example.com" })
	git(dir, { "config", "user.name", "Test" })
	fs.writeStringToFile(path.join(dir, "README.md"), "init\n")
	git(dir, { "add", "README.md" })
	git(dir, { "commit", "-m", "initial" })
	return dir
end

test.suite("resolvePullRequestMergeBase", function(suite)
	suite:case("returns nil without a pull request head commit", function(assert)
		assert.eq(resolvePullRequestMergeBase(nil), nil)
		assert.eq(resolvePullRequestMergeBase(""), nil)
	end)

	suite:case("returns the parent merge commit for a stacked pull request merge checkout", function(assert)
		local repo = createRepo()
		local mainSha = git(repo, { "rev-parse", "HEAD" })

		-- Parent PR branch adds one changelog entry.
		git(repo, { "checkout", "-b", "parent" })
		fs.createDirectory(path.join(repo, ".changes"), { makeParents = true })
		fs.writeStringToFile(path.join(repo, ".changes", "parent.luau"), 'return { summary = "parent" }\n')
		git(repo, { "add", ".changes/parent.luau" })
		git(repo, { "commit", "-m", "parent entry" })
		local parentHead = git(repo, { "rev-parse", "HEAD" })

		-- Child PR branch adds its own changelog entry on top of parent.
		git(repo, { "checkout", "-b", "child" })
		fs.writeStringToFile(path.join(repo, ".changes", "child.luau"), 'return { summary = "child" }\n')
		git(repo, { "add", ".changes/child.luau" })
		git(repo, { "commit", "-m", "child entry" })
		local childHead = git(repo, { "rev-parse", "HEAD" })

		-- Simulate GitHub's native stack merge commit: parent merged into main,
		-- then child merged into that parent merge commit.
		git(repo, { "checkout", "--detach", mainSha })
		git(repo, {
			"merge",
			"--no-ff",
			"-m",
			"Merge parent into main",
			parentHead,
		})
		local parentMerge = git(repo, { "rev-parse", "HEAD" })
		git(repo, {
			"merge",
			"--no-ff",
			"-m",
			"Merge child into parent merge",
			childHead,
		})

		local base = resolvePullRequestMergeBase(childHead, repo)
		assert.eq(base, parentMerge)

		-- Diffing against that base reports only the child's entry.
		local diff = git(repo, {
			"diff",
			"--name-only",
			"--diff-filter=A",
			`{base}...HEAD`,
			"--",
			".changes",
		})
		assert.eq(diff, ".changes/child.luau")

		fs.removeDirectory(repo, { recursive = true })
	end)

	suite:case("returns nil when HEAD is the pull request head commit itself", function(assert)
		local repo = createRepo()
		git(repo, { "checkout", "-b", "feature" })
		fs.writeStringToFile(path.join(repo, "a.txt"), "a\n")
		git(repo, { "add", "a.txt" })
		git(repo, { "commit", "-m", "feature" })
		local headSha = git(repo, { "rev-parse", "HEAD" })

		assert.eq(resolvePullRequestMergeBase(headSha, repo), nil)

		fs.removeDirectory(repo, { recursive = true })
	end)

	suite:case("returns nil when HEAD is a merge commit on the pull request branch itself", function(assert)
		local repo = createRepo()
		git(repo, { "checkout", "-b", "side" })
		fs.writeStringToFile(path.join(repo, "side.txt"), "side\n")
		git(repo, { "add", "side.txt" })
		git(repo, { "commit", "-m", "side" })

		git(repo, { "checkout", "main" })
		fs.writeStringToFile(path.join(repo, "main.txt"), "main\n")
		git(repo, { "add", "main.txt" })
		git(repo, { "commit", "-m", "main" })

		git(repo, {
			"merge",
			"--no-ff",
			"-m",
			"Merge side",
			"side",
		})
		local branchMergeHead = git(repo, { "rev-parse", "HEAD" })

		assert.eq(resolvePullRequestMergeBase(branchMergeHead, repo), nil)

		fs.removeDirectory(repo, { recursive = true })
	end)
end)
