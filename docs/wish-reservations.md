# Wish reservations

A connected recipient with an active list grant may reserve one wish. The list
owner cannot reserve their own wish. A wish has at most one reservation.
Reservations default to hidden from the list owner; choosing visibility (#20),
showing reservations to other recipients (#21), and cancellation (#22) are
separate stories.

The reservation document uses `res:<wishId>` in the list partition. Its
creation is batched with conditional replacements of the observed list and
wish versions. A concurrent grant change, list deletion, or wish change cannot
commit the stale reservation; a duplicate reservation cannot replace the
first. Connection and profile checks remain cross-container point-in-time
checks; lifecycle coordination is still needed before public release.

Removing a wish deletes its reservation as well. Account deletion and
connection removal must preserve or release reservations according to their
own stories. A reservation is an online operation and is never queued offline.
