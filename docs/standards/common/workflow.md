## Commit and release workflow

Grant is the sole developer. Deliver on `main`; do not create pull requests.
Work directly on main when safe. Temporary local branches/worktrees may isolate
overlapping work; they are not production targets. Never switch an occupied
checkout or integrate unrelated work without inspecting the exact scope.
Preserve unrelated local work and existing staged changes. Inspect the current
branch before editing; do not switch branches, merge, reset or stash someone
else's work merely to satisfy this convention. Use an isolated worktree when needed.

### Dependencies before new features

Before implementing a new feature in any app or site, review and update all of
that project's dependencies first. Inventory runtime/framework, production,
development, build and test packages, transitive lockfile dependencies, vendored
client libraries and applicable toolchain pins. Check current stable releases and
security advisories using authoritative sources; an install that merely satisfies
an old lockfile is not an update check. If everything is current, record that
result rather than creating an empty dependency commit.

Prepare dependency updates as a separate maintenance change before feature code.
Review release notes, supported runtimes, compatibility, migration requirements,
licences and security impact; update declarations, locks and generated/vendor
assets together where the project requires them. Do not silently ignore a newer
major release because the existing constraint excludes it. Identify breaking
changes and resolve the upgrade plan with Grant before changing established
interfaces, workflows or data. An abandoned dependency needs a maintained
replacement or an explicit decision from Grant, not an indefinite silent pin.

Shared framework/runtime pins and testing dependencies must be updated through
their canonical owner and coordinated with the testing workstream. Do not fork
shared policy, overwrite concurrent work, relax checks or mix an unrelated
workstream's changes into the dependency update. Preserve provider API contracts
unless their migration is explicitly included and reviewed.

Run the project's required dependency/security audits and affected verification,
including a clean reproducible build and the full suite required for dependency
changes. Resolve failures before starting the feature. Present the exact dependency
commit proposal and obtain approval; commit it separately, then ask separately
whether to push/deploy that update. A deferred production push does not prevent
feature work once the dependency baseline is verified and locally committed.
If an update is blocked or must be deferred, explain the exact dependency,
reason, risk and follow-up, and obtain Grant's explicit exception before beginning
the feature. Feature authorisation alone does not waive this rule or approve a
commit, release or deployment. This gate applies to new feature work; it does not
require restarting an already active task or delay an urgent defect investigation.

### When to propose a commit

Proactively propose a commit when a coherent feature, fix, content batch or
documentation task is finished and its relevant checks are complete. Do not wait
for Grant to remember to ask. For a larger task, propose at a complete, independently
reviewable milestone before starting unrelated work. Do not prompt after every
file edit or package unrelated work together. If required checks fail, explain
what remains and resolve it before describing the change as ready. If Grant
defers, keep the changes local and revisit at the next agreed milestone.

### Explicit approval before every commit

Complete the authorised edits and relevant verification first. Then **ask Grant
for approval before each individual commit**, including documentation, content,
generated data, dependency, release, revert and merge commits. Before asking, show:

1. Repository and branch, and a concise summary of what changed and why.
2. Exact proposed file/hunk scope; identify unrelated changes being excluded.
3. Verification actually performed and its results; disclose failures, skips and
   checks not run. Describe any material migration, security or rollback impact.
4. The **exact full proposed commit message**, including its body/trailers, in a
   code block.
5. A clear request to approve that one commit.

Wait for an explicit affirmative reply. A request to implement a feature, this
standing policy, an earlier commit approval, silence, or an unattended schedule
does not approve a later commit. Each proposed commit in a multi-repository or
multi-commit task needs its own approval; never infer approval for the whole batch.
If the diff, message, base revision or relevant verification changes, present the
updated proposal and obtain fresh approval. Immediately before an approved commit,
recheck the branch and staged diff against the approved scope. Do not include
unrelated staged files or silently restage a changed file.

Commit approval authorises only that commit. Ask the separate production question
after the commit succeeds, as specified below. Tagging, publishing and deployment
also require explicit authority for their effects. Disclose auto-deploy side effects.
Do not invoke scripts, tools, hooks, agents or workflows that commit on your behalf
to bypass this gate. Scheduled agents may prepare and validate changes, but must
stop before any commit and present the proposal. Older unattended publishing
exceptions do not waive this requirement. If a publisher chooses the message or
candidate dynamically, establish its exact message and candidate before approval;
if it cannot preserve them, stop and report the limitation. Respect tool-level
denials; approval does not permit bypassing a blocked command.

### Separate production prompt after committing

After the individually approved commit succeeds, report its SHA and proactively
ask: **"Do you want me to push this to production now?"** This is a separate
decision after the commit, not part of the commit-approval question. Explain the
actual remote/branch or deployment target, every outgoing commit (including any
earlier unpushed work), whether pushing triggers production, relevant release
checks and any remaining blockers. Do not include unrelated outgoing commits
without explicit approval. If the project has no production target, say so and
offer the applicable remote-only push instead; do not invent or create hosting.

Wait for an explicit affirmative reply before pushing or triggering deployment.
If Grant declines or defers, leave the commit local. If checks still need a remote
push to run, explain that sequence and the deployment gate; do not claim CI has
already passed. Production approval never waives required verification. If the
commit fails, report that failure and do not offer production as if it succeeded.
Reconfirm if the outgoing scope or target changes. A script that commits and
pushes in one uninterrupted action cannot satisfy these two decision points: use
a verified commit-only step followed by a separately authorised push/deploy step,
or stop and explain the limitation. Do not bypass existing publisher safeguards.

### Render workspace selection

Grant has explicitly selected **Grant Rayner's Workspace** for his own Render
resources. Workspace ID: `tea-cspvbs8gph6c739fq5j0` (confirmed 1 December 2026).
This is the standing workspace-selection instruction, including in new chats.
Pass this ID as `workspaceId` on Render tool calls that support it; do not rely on
an implicit or previously selected session workspace. Do not ask Grant to select
it again merely to inspect or manage his Render resources.

If the workspace is unavailable, its identity conflicts with the account listing,
or the task concerns a customer's Render account, resolve the actual target before
proceeding. Honour any fresh confirmation enforced by the connector or tool and
explain that requirement; do not bypass it. Workspace selection does not authorise
commits, pushes, deployments or configuration changes. Retain the separate approval
gates and verify each service, environment and revision before a mutation. This
instruction does not imply that every app or site is hosted on Render.

### Commit content and messages

Keep commits small and coherent, with one purpose. Use Conventional Commits:
`type(scope): imperative description`. Allowed types: `feat`, `fix`, `content`,
`docs`, `refactor`, `test`, `build`, `ci`, `perf`, `style`, `chore`, `revert`.
Scope is optional. Use `!` and explain `BREAKING CHANGE:` when compatibility is
broken. Explain the reason and material consequences in the body; refer to actual
verification evidence where appropriate. Never invent test, approval or review
claims or put secrets/customer data in messages. Do not use CI-skip flags to bypass
required release checks. Correct published history with a new approved commit;
do not amend, rebase, force-push or move published release tags.

Examples: `fix(auth): reject expired invitations`,
`content(lessons): expand the Module 2 recap`,
`build(deps): update Puma for security fixes`,
`chore(release): prepare 1.2.0`.

### Versions, release notes and evidence

Version each app/site independently using `MAJOR.MINOR.PATCH` and signed annotated
`vX.Y.Z` release tags. Where the tool harness denies tag creation (including the
current Claude configuration), tagging is an owner-run release step. Prepare the
exact tag, tested SHA and signing/verification procedure; do not bypass the denial
or change permissions implicitly. Never move/delete published tags. Major means an incompatible documented interface/workflow;
minor means compatible functionality; patch means compatible fixes/maintenance.
Content-only publication batches use patch by local convention. Define the
compatibility surface. Preserve existing version sequences; establish `1.0.0`
only for a verified, approved first production baseline (`0.x` for pre-production).
Use root `VERSION` as the app/site source of truth unless an existing canonical
version mechanism applies; Abqari keeps `lib/abqari/version.rb`. Site and engine
versions are independent. Bump at release time, not on every development commit.

Maintain curated `CHANGELOG.md` entries under `Unreleased` with meaningful changes;
date and group them for release. Use Added, Changed, Deprecated, Removed, Fixed and
Security where applicable. User-facing changes pages should render these notes,
not raw Git logs; Sinatra uses authenticated `/changes`, static sites `/changes/`.
Keep these pages available by direct URL only; do not add visible navigation or
footer links. Language controls within a Changes page may remain.
Build the displayed version/revision from release metadata, not runtime Git access.
Keep private approvals, security detail and operational evidence out of public
notes and static build output. If versioning, pages or tooling are absent, report
the rollout gap; do not silently add or claim them during unrelated work.

For a release: prepare version/notes, obtain commit approval, commit, verify that
exact final revision in a clean checkout, then obtain the applicable tag/publish/
deploy authorisation. Deploy the tested revision/artifact only after required
checks actually pass. Record version, full SHA, artifact identity/digest, actual
checks/results, review and authorisation references, deployment identity/time/
outcome, live revision and rollback target. Include configuration, migrations,
data/key impacts and database recovery separately. Keep failed/partial outcomes.
Store restricted evidence outside public builds with protected off-machine copies
under the management-system retention schedule; Git alone is not immutable evidence.
Label owner self-review honestly; AI review is not independent human review.
Arrange independent review for high-risk security changes. Emergency changes still
require commit approval; record any separately authorised release-check exception,
reason, compensating control, expiry and prompt follow-up. Never fabricate audit
conformity or retrospectively approve an action.

## Concurrent work and divergence

A single developer can have multiple chats/tools editing concurrently. Inspect the
branch, status and staged diff; coordinate ownership and recheck before writing or
committing. Never automatically pull/merge a diverged branch. Inspect the proposed
result and obtain individual approval for any resulting merge commit. Testing is
a separately maintained standard; follow its current project instructions.
