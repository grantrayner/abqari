# Common security requirements

Use existing reviewed framework controls and explicit app adapters. Default-deny
authorisation applies to each operation and object, including exports, background
work, APIs and static/private downloads. Authentication and a role check do not
grant access to every record. Test allowed and denied paths and cross-account IDs.

Validate types, sizes and operation-specific writable fields. Parameterise SQL;
allowlist dynamic identifiers. Escape for the actual output context; HTML escaping
alone does not make JavaScript, CSS or URLs safe. Secrets, private source evidence
and AI instruction files must not enter public builds, client bundles or logs.
Logs use reviewed structured events and selected fields; never raw request/job
payloads, credentials, bearer URLs, customer content or unscreened exception text.

Use verified TLS, bounded request/provider limits and narrowly scoped credentials.
Do not weaken CSP, CSRF, session revocation, sanitisation or TLS to make a feature
work. Public/provider callbacks have explicit narrowly tested verification adapters.
Keep production errors safe and operational diagnostics restricted and correlated.

Record security exceptions with scope, rationale, owner, compensating control,
review date and the check needed to close them. App-specific configuration is not
an implicit exception. Changes to authentication, cryptography, trust boundaries,
data deletion or external data egress need focused review and regression evidence.

Backup/restore and rollback plans distinguish code, schema, data and keys. Do not
claim that a down migration restores deleted data. Preserve audit evidence and
apply the management-system retention schedule. Written instructions and AI review
do not establish conformity, independent human review or successful control operation.

Technical references:
- https://cheatsheetseries.owasp.org/cheatsheets/Authorization_Cheat_Sheet.html
- https://cheatsheetseries.owasp.org/cheatsheets/Logging_Cheat_Sheet.html
