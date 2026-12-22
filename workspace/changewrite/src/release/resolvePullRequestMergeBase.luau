local process = require("@std/process")

local chomp = require("@root/chomp")
local config = require("@root/config")

local function revParse(rev: string, cwd: string?): string?
	local args = {
		config.gitCmd,
		"rev-parse",
		"--verify",
		"--quiet",
		`{rev}^\{commit}`,
	}
	local result = if cwd then process.run(args, { cwd = cwd }) else process.run(args)
	if not result.ok then
		return nil
	end
	local sha = chomp(result.stdout)
	return if sha ~= "" then sha else nil
end

--[[
	Returns the first parent of GitHub's synthetic pull-request merge commit
	(`refs/pull/<n>/merge`), or nil when `HEAD` is not such a merge commit.

	Under GitHub native stacks, `GITHUB_BASE_REF` is set to the stack's root
	branch (such as `main`) even while the pull request's merge commit merges
	the child head onto the parent pull request's merge commit. Reading `HEAD^1`
	directly gives the exact commit GitHub merged this pull request onto, so the
	entry diff counts only this pull request's additions.
]]
local function resolvePullRequestMergeBase(prHeadSha: string?, cwd: string?): string?
	if not prHeadSha or prHeadSha == "" then
		return nil
	end

	local headSha = revParse("HEAD", cwd)
	if not headSha or headSha == prHeadSha then
		return nil
	end

	local secondParent = revParse("HEAD^2", cwd)
	if secondParent ~= prHeadSha then
		return nil
	end

	return revParse("HEAD^1", cwd)
end

return resolvePullRequestMergeBase
