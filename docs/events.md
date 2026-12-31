# Events

Event documents use their own partitions in the existing `lists` container.
Participant discovery returns candidates, not authorized results. The API
point-reads and authorizes each event and fences its version before returning
it. Participant access requires the same connection generation as at creation;
disconnecting and reconnecting does not restore access. Profile, relationship
and event checks span containers and are not atomic.

The organizer's export includes all participants; another participant's export
includes only their own participant ID. Account deletion (#7) must incorporate
event records before public use. Date polls, recurring events and draws are
separate stories.
