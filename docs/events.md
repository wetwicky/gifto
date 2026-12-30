# Events

The event store is a foundation only; it is not exposed by an API. Event
documents use their own partitions in the existing `lists` container.
Participant discovery returns candidates, not authorized results. A future
API must point-read and authorize each event and fence its version before
returning it.

Before public use, event delivery must define connection-revocation behavior
and incorporate event data in personal-data export (#41) and account deletion
(#7). Date polls, recurring events and draws are separate stories.
