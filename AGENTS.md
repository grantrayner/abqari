# AI entry point: abqari

Read these project-local instructions before making changes:

1. [Commit and release workflow](docs/standards/common/workflow.md).
2. [Engineering and comments](docs/standards/common/engineering.md).
3. [Common security](docs/standards/common/security.md).
4. [Stack instructions](docs/standards/stacks/abqari-engine.md) and their applicable topic files.
5. [Project facts and exceptions](docs/standards/project.md).
6. [Product-specific instructions](AI-PROJECT.md).

The workflow requires an exact proposal and individual approval before every
commit, followed by a separate production prompt after it succeeds. No PRs.
Preserve unrelated work and coordinate concurrent edits. Do not infer approval
from implementation authority or a previous commit.

Engineering snapshots are generated from `claude-shared/standards`; edit the
canonical source and distribute a reviewed release, not individual copies.
Run `python3 bin/check-standards` to verify the installed snapshot. Testing policy,
runners, fixtures, CI and test manifests are independently maintained; follow the
current project testing instructions and do not overwrite another workstream.
