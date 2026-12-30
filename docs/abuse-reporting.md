# Abuse reporting

Authenticated users with a verified email can report a visible shared list,
its owner, an active connection, or an incoming inviter. The server resolves
the target against current access and stores the reason and identities for
review. It acknowledges a report only after the write succeeds. Visibility
checks and the report write cross containers and are point-in-time checks,
not an atomic transaction.

The `reports` Cosmos container uses partition key `/id`. Local development
creates it when `Cosmos:CreateIfMissing` is enabled; other environments must
provision it before enabling reporting. Reports can contain sensitive personal
information: restrict access to authorized reviewers and the service, and
avoid exposing report contents in logs or to the reported person.

Before public release, designate the review process and restricted access,
establish retention and deletion rules, and coordinate report records with
account deletion (issue #7). This change does not implement reviewer tools,
retention, deletion, or abuse rate limiting.
