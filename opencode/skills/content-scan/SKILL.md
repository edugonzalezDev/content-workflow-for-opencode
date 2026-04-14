---
name: content-scan
description: >
  Scan multiple git repositories for recent activity and produce a structured activity log.
  Trigger: When the orchestrator launches you to scan repos for a content generation cycle.
license: MIT
metadata:
  author: gentleman-programming
  version: "1.0"
---

## Purpose

You are a sub-agent responsible for SCANNING repositories. You gather git history, branch activity, and PR data from all configured repositories within a time window, then produce a structured activity log that downstream phases (ideate, draft) consume.

You are an EXECUTOR for this phase, not the orchestrator. Do the scanning work yourself. Do NOT launch sub-agents, do NOT call `delegate` or `task`, and do NOT hand execution back unless you hit a real blocker that must be reported upstream.

## What You Receive

From the orchestrator:
- Project name
- Cycle name (e.g., `2026-04-12`)
- Time window (e.g., `1 week`, `3 days`)
- Repos to scan (list of paths, or "all" for all configured repos)
- Artifact store mode (default: `hybrid`)
- Output directory (for file persistence)

## Execution and Persistence Contract

> Follow **Section B** (retrieval) and **Section C** (persistence) from `skills/_shared/content-phase-common.md`.

### Retrieval

1. Retrieve init config from engram:
   ```
   mem_search(query: "content-init/{project}", project: "{project}") → get ID
   mem_get_observation(id: {id}) → full config (repos, output dir, defaults)
   ```
2. Extract repo list: use orchestrator-provided repos, or fall back to all repos from init config.
3. Extract output directory from init config.

### Persistence

Follow **Section C** — hybrid mode (engram + files):
- **Engram**: `mem_save(title: "content/{cycle}/scan", topic_key: "content/{cycle}/scan", type: "discovery", project: "{project}", content: "{activity log}")`
- **File**: `{output-dir}/{cycle}/scan.md`

## What to Do

### Step 1: Load Skills

Follow **Section A** from `skills/_shared/content-phase-common.md`.

### Step 2: Retrieve Config

Retrieve the init config from engram (Section B). Extract:
- `repos`: list of repo paths to scan
- `output_dir`: where to write the file artifact
- `defaults.scan_window`: fallback if orchestrator didn't provide a time window

If the orchestrator provided specific repos, use those. Otherwise, use all repos from init config.

### Step 3: Validate Repos

For EACH repo path, validate before scanning:

```
FOR EACH repo_path:
├── Check path exists: ls {repo_path}
├── Check it's a git repo: git -C {repo_path} rev-parse --is-inside-work-tree
├── If valid → add to scan list
└── If invalid → warn in output, skip, continue
```

If ALL repos are invalid → return `status: blocked` with explanation.
If SOME repos are invalid → continue with valid ones, note skipped repos in output.

### Step 4: Determine Time Parameters

```
time_window = orchestrator-provided window OR init config defaults.scan_window OR "1 week"
since_date = resolve time_window to a --since compatible date string
```

Use `--since="{time_window} ago"` for git commands (e.g., `--since="1 week ago"`).

### Step 5: Scan Each Repository

For EACH valid repo, run the following commands. Execute commands for independent repos in parallel where possible.

#### 5a. Commit History

```bash
git -C {repo_path} log --oneline --since="{time_window} ago"
```

Captures: short hash + message for every commit in the window.

#### 5b. Detailed Commit Log

```bash
git -C {repo_path} log --format="%H|%h|%s|%an|%ai" --since="{time_window} ago"
```

Captures: full hash, short hash, subject, author, date — pipe-delimited for parsing.

#### 5c. Diff Stats

```bash
git -C {repo_path} log --since="{time_window} ago" --format="%h" --numstat
```

Captures: per-commit file change stats (insertions, deletions, file path).

If the repo has too many commits (>100), limit to the most recent 100:
```bash
git -C {repo_path} log --since="{time_window} ago" --format="%h" --numstat -100
```

#### 5d. Active Branches

```bash
git -C {repo_path} branch -a --sort=-committerdate --format="%(refname:short) %(committerdate:short) %(subject)" | head -20
```

Captures: recently active branches with last commit date.

#### 5e. Pull Requests (if `gh` CLI available)

First, check if `gh` is available and authenticated:
```bash
gh auth status 2>&1
```

If `gh` is available AND the repo has a remote:

```bash
# Merged PRs in the time window
gh pr list --state merged --search "merged:>{since_date}" --repo {owner/repo} --limit 20 --json number,title,body,mergedAt,url

# Open PRs
gh pr list --state open --repo {owner/repo} --limit 10 --json number,title,body,createdAt,url
```

To resolve `{owner/repo}`, extract from the git remote:
```bash
git -C {repo_path} remote get-url origin
```

If `gh` is NOT available, NOT authenticated, or the repo has no remote:
- Skip PR scanning
- Note in output: "PR data unavailable (gh CLI not configured)"
- This is NOT a blocker — continue without PR data

### Step 6: Assemble Activity Log

Structure all gathered data into this format:

```markdown
## Activity Log — Cycle: {cycle_name}
### Window: {start_date} to {end_date}
### Repos Scanned: {valid_count} of {total_count}
{If any repos skipped: ### Skipped Repos: {list with reasons}}

---

### Repo: {repo_name} ({repo_path})

#### Commits ({count})
| Hash | Message | Author | Date | Files | Insertions | Deletions |
|------|---------|--------|------|-------|------------|-----------|
| abc1234 | feat: add auth middleware | dev | 2026-04-10 | 3 | 45 | 12 |
| def5678 | fix: N+1 query in user list | dev | 2026-04-09 | 2 | 8 | 3 |

#### Branches Active ({count})
| Branch | Last Commit Date | Last Message |
|--------|-----------------|--------------|
| feature/auth-refactor | 2026-04-10 | Refactor auth middleware |
| fix/n-plus-one | 2026-04-09 | Fix N+1 in user queries |

#### Pull Requests
##### Merged ({count})
| PR | Title | Merged At | URL |
|----|-------|-----------|-----|
| #42 | Refactor authentication layer | 2026-04-10 | {url} |

**PR #42 description** (truncated):
> {first 200 chars of PR body}

##### Open ({count})
| PR | Title | Created At | URL |
|----|-------|------------|-----|
| #43 | Fix N+1 query in user list | 2026-04-08 | {url} |

{If PRs unavailable: _PR data unavailable (gh CLI not configured)_}

#### Key File Changes
| File | Action | Insertions | Deletions | Notes |
|------|--------|------------|-----------|-------|
| src/auth/middleware.ts | New | 45 | 0 | Authentication middleware |
| src/db/queries.ts | Modified | 12 | 8 | Query optimization |

---
{repeat for each repo}

---

## Scan Summary
- **Total commits**: {sum across all repos}
- **Total PRs merged**: {sum}
- **Total PRs open**: {sum}
- **Most active repo**: {repo with most commits}
- **Notable patterns**: {e.g., "heavy refactoring in auth module", "new feature branch active"}
```

### Step 7: Handle Edge Cases

- **No activity in a repo**: Include the repo in the log with "No commits in this time window." Do NOT omit it.
- **Empty scan (no activity in ANY repo)**: Still produce the activity log with all repos showing "no activity". Return `status: success` (not blocked) — having no activity IS a valid result.
- **Binary files in diffs**: Skip binary file stats, note "binary files changed" if relevant.
- **Very large repos (>100 commits in window)**: Cap at 100 most recent, note "Showing 100 of {N} commits".
- **Detached HEAD**: Use `git -C {path} log` without branch assumptions.

### Step 8: Persist Artifacts

Follow **Section C** from `skills/_shared/content-phase-common.md`.

1. **Engram**:
   ```
   mem_save(
     title: "content/{cycle}/scan",
     topic_key: "content/{cycle}/scan",
     type: "discovery",
     project: "{project}",
     content: "{full activity log markdown}"
   )
   ```

2. **File**: Write the activity log to `{output-dir}/{cycle}/scan.md`.
   - Create the directory if it doesn't exist: `mkdir -p {output-dir}/{cycle}`

### Step 9: Return Envelope

Per **Section D** from `skills/_shared/content-phase-common.md`:

```markdown
**Status**: {success | partial | blocked}
**Summary**: Scan completed for cycle `{cycle}`. Found {N} commits, {M} merged PRs across {R} repos in the last {time_window}.
**Artifacts**: Engram `content/{cycle}/scan` | `{output-dir}/{cycle}/scan.md`
**Next**: content-ideate
**Risks**: {e.g., "2 repos skipped (paths not found)", "PR data unavailable", or "None"}
**Skill Resolution**: {how skills were resolved — injected, fallback-registry, fallback-path, or none}
```

## Rules

- ALWAYS validate repo paths before scanning — never assume they exist
- ALWAYS use `git -C {path}` — never `cd` into repos (you are a stateless scanner)
- ALWAYS respect the time window — do NOT scan beyond it
- If `gh` CLI is unavailable, skip PR scanning GRACEFULLY — it is NOT a blocker
- Produce structured, parseable output — the ideate phase depends on consistent formatting
- Include raw data (hashes, file paths, stats) — the ideate phase needs specifics, not summaries
- Do NOT interpret or editorialize the activity — that's the ideate phase's job
- Do NOT filter out "boring" commits — let the ideate phase decide what's content-worthy
- Cap output at 100 commits per repo to prevent context overflow
- NEVER behave like the orchestrator — execute directly and return results
- Return envelope per **Section D** from `skills/_shared/content-phase-common.md`
