# Events

Event documents use their own partitions in the existing `lists` container.
Participant discovery returns candidates, not authorized results. The API
point-reads and authorizes each event and fences its version before returning
it. Participant access requires the same connection generation as at creation;
disconnecting and reconnecting does not restore access. Profile, relationship
and event checks span containers and are not atomic.

The organizer's export includes all participants; another participant's export
includes only their own participant ID. Account deletion (#7) must incorporate
event records before public use. Yearly events retain their original date and
compute the next occurrence using the current UTC date; the event day remains
current until that UTC day ends. A February 29 anniversary falls on February 28
in non-leap years and returns to February 29 in leap years.

An organizer can run one exchange draw per occurrence.
Every participant is assigned exactly one different participant; each may read
only their own recipient. A draw is an ETag-conditional event update, so
concurrent attempts cannot replace it. The organizer's current connection to
each active participant is checked before drawing. Recipient reads and personal
exports suppress assignments when the recipient is inactive or their original
connection to the organizer is gone. Relationship, profile and event checks span
containers and cannot fence concurrent changes atomically. Account deletion
(#7) must incorporate draw assignments before public use. Date polls are a
separate story.

An organizer may explicitly exclude directed giver-recipient pairs, or both
directions for a couple. A prior pairing can be excluded only when supplied by
the organizer; previous private assignments are never queried for exclusions.
Rules are used only for the current attempt, not stored. Constrained draws
support up to 128 participants and 4096 directed exclusions. The randomized
matching finds a complete assignment when one exists but is not guaranteed to
sample all valid assignments with equal probability. If none exists, the API
returns an explanation and does not store a partial result.
