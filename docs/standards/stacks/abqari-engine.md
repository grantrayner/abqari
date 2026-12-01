# Abqari engine profile

Read repository docs/releasing.md before version-shaped changes and CONTRIBUTING.md
for engine design/compatibility principles. Preserve lib/abqari/version.rb as the
version authority and the existing sequence. Version-bearing files move together
at release time; changes enter CHANGELOG.md under Unreleased with the code change.

Keep packaging, downstream compatibility and clean-install requirements. Follow
the engine's maintained verification/release commands, including the clean-container
release gate where required. Do not publish or tag without explicit authority.
Tool-level tag denial makes tagging an owner-run step, not a reason to bypass it.

Preserve Erubi escaping, safe raw-output checks and parser/minifier invariants.
Engine packages exclude private instructions/evidence and maintainer-only files
according to the gemspec contract. A site's release is separate from RubyGems.
