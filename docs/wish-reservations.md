# Wish reservations

A connected recipient with an active list grant may reserve one wish. The list
owner cannot reserve their own wish. A wish has at most one reservation.
Reservations default to hidden from the list owner; choosing visibility (#20)
is a separate story. Other granted recipients see the
reserver's display name, or a name-free fallback; owners cannot access that
view. Reservation status is rechecked on refresh and reconnect and retained
read-only in memory while offline. Stale Cosmos query results can temporarily
show outdated status; creation still rejects duplicates.

The reservation document uses `res:<wishId>` in the list partition. Its
creation is batched with conditional replacements of the observed list and
wish versions. A concurrent grant change, list deletion, or wish change cannot
commit the stale reservation; a duplicate reservation cannot replace the
first. Connection and profile checks remain cross-container point-in-time
checks; lifecycle coordination is still needed before public release.

Only the reserver can cancel. Their reservation remains cancellable after
sharing or connection access is removed; discovery returns identifiers and
creation time, not revoked list or wish content. Cancellation identifies the
specific reservation version and uses a conditional delete; stale requests
cannot cancel a replacement. Refresh after reserving to obtain its version.
Revoked entries can be hard to distinguish because their content is hidden.

Removing a wish deletes its reservation as well. Account deletion (#7) is not
implemented and must release all reservations when added; connection removal
(#13) must preserve them. Reservation changes are online only and never queued.
