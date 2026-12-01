# Engineering and commenting

Use the project's declared stack and supported dependencies. Read the affected
implementation and its current contracts before copying a neighbouring pattern.
Existing code is evidence, not authority to repeat a known defect. Preserve
unrelated work and prefer incremental, independently reviewable changes.

## Boundaries and consistency

Keep domain policy in models/services, transport in controllers/adapters and
presentation in views. Prefer small explicit interfaces and named inputs over
hidden global state. Extract a shared component when its contract is genuinely
common; keep product roles, tenancy, billing and provider policy in app adapters.
Do not add a dependency or abstraction solely to make files look alike.

Use the selected design family and shared accessibility/interaction conventions.
Do not replace a product's visual identity as an incidental refactor. Keyboard,
focus, labels, contrast, mobile and RTL behaviour matter where applicable.

## Comments

Explain non-obvious intent and contracts: security invariants, lock ordering,
transaction/retry guarantees, units/time zones, protocol constraints, compatibility
workarounds and measured performance choices. Document a class/module's purpose
when it is not obvious. Shared public APIs need enough information about inputs,
outputs, errors and side effects to prevent misuse; use YARD where helpful, not
boilerplate on every method.

Avoid line-by-line narration, redundant filename headers, decorative separators,
commented-out code and running change diaries. Keep concise rationale near the
code; put lengthy history/alternatives in decision records. TODOs need a reason
and tracked follow-up; temporary exceptions need an owner and review date. Update
or remove comments with behaviour. Comments never replace enforcement or tests.
Do not reorder whole files just to apply a declaration-order convention.

## Verification ownership

Follow the project's maintained testing standard and existing verification entry
point. These engineering standards deliberately do not duplicate testing policy,
coverage floors, runtime pins, fixtures, CI configuration or runner implementation.
For Sinatra, read `docs/testing-standard.md` in the repository. Its canonical source
is the separately maintained `claude-shared/testing/STANDARD.md`.
Coordinate overlapping edits; never overwrite changes from another chat or tool.
Do not update a test manifest merely to conceal unexpected drift.

Run checks appropriate to the actual change. Report failures, skipped/unavailable
checks and the exact scope verified. UI changes need meaningful browser/visual
verification. Use isolated test data and synthetic integrations; ordinary checks
must not reset a developer database, use customer data or contact live providers.
Operational changes to development/production data are separate targeted actions.

## Dependencies and performance

Read authoritative version/lock/config files instead of copying runtime versions
from old prose. Update dependencies deliberately with compatibility/security review.
Keep reproducible locks and supported provider API versions. Measure before tuning.
Bound collections, batches, external waits and retries; document cache invalidation
and privacy boundaries. Define budgets from representative app journeys, not one
invented timing threshold for every product.
