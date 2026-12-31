# Shared purchases

A reserver with current access to the shared list can create one purchase per
reservation. Its currency is captured
from the wish amount when present, otherwise from the chosen currency or the
reserver's preference. Participant amounts use ten-thousandths and are never
converted. The reserver may add themselves and existing connections; the list
owner cannot be added. Adding a participant does not send an invitation or
notification.

The reservation, wish and list are fenced when a purchase is created. Reads and
participant changes are fenced against the current reservation and purchase
versions. Once a settlement is recorded, participant changes must stop; the
settlement implementation must update the purchase and settlement atomically.
The participant check against a connection is not atomic across containers.

The reserver's data export includes all recorded contributions; a participant's
export includes only their own. Reservation tokens are never exported.
Cancelling a reservation or deleting a wish leaves the purchase document for
history, but the list deletion cascade currently removes it. Account deletion
(issue #7), settlement history (issue #26), and their retention and concurrency
rules must incorporate these documents before public use.
