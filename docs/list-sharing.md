# Selective wishlist sharing (#12)

## Owner and recipient journeys

Open an owned list, choose **Share this list**, and enable only the connections
that may see its wishes. Every list remains private by default. Each switch is
independently labelled, indicates access, and is disabled during a request or
offline. Success is reported only after API confirmation. Conflicts reload
settings; they do not silently overwrite another device's choices. Disable a
switch to revoke access. English and French copy are provided.

The home toolbar's **Shared with me** opens only explicitly granted lists.
Opening one displays complete wish names, notes and clickable HTTP(S) links,
with no owner editing actions or reservation information. There is no public
directory, profile lookup, or discovery of an owner's unshared lists.
Each discovery row attributes the list to its active connected owner's current
display name. Missing names use a localized unnamed-connection label, never an
email or owner ID. Identical or missing display names can still be ambiguous;
the lists remain independently addressable by their stable list IDs.

This recipient journey covers #16: a connected recipient can open the shared
Noël list and see names, notes and links, without discovering unshared lists.
Connection removal and reservation lifecycle details are described in
[connection invitations](connection-invitations.md) and
[wish reservations](wish-reservations.md).

## API and storage

- `GET /v1/connections`: the caller's active, verified-email-bound connections;
  stable profile IDs, display names and connection versions, never email addresses.
- `GET /v1/lists/{listId}/sharing`: owner-only eligible connections and current
  grants, with the list `etag`. A vanished connection's existing grant is returned
  without a name, permitting revocation without looking up that profile.
- `PUT /v1/lists/{listId}/sharing/{connectionId}` grants access to an active
  connection. Here `connectionId` is the connection's stable bound profile ID,
  as returned by the connection/settings APIs, not an email or Firebase UID.
- `DELETE` on that path revokes access, without requiring the target connection
  or profile to remain active. It still requires the active, verified owner.
- Mutations require the list `etag` in `If-Match` (428 missing, 412 stale).
  Both successful changes and same-state duplicates validate the Cosmos ETag.
  Concurrent callers with the same version get at most one changed-state
  success; retry requires rereading authority. Each mutation changes only the
  requested grant. No blind retries or wildcard `If-Match`.
- `GET /v1/shared-lists` queries only active lists containing the caller's grant,
  then point-reads and authorizes every candidate. Its separate
  `SharedListSummary` projection adds nullable `ownerDisplayName` from the
  active connection's profile, without changing owner list responses. Names
  refresh with discovery, subject to profile consistency and lifecycle races.
- `GET /v1/lists/{listId}` now also permits explicitly granted connected
  recipients. Owner writes remain owner-only. Unauthorized, ungranted, revoked,
  malformed, unknown and deleting lists return the same 404.

No new container, dependency or data migration is needed. Existing `Grants`
holds stable profile IDs on the list document in its `/listId` partition.
`GrantVersions` binds each grant to the current connection incarnation.
An absent version represents a legacy connection and grant; after removal and
reconnection a fresh version means old grants no longer authorize access.
Re-sharing explicitly records the new version. A share racing removal can still
write the old version, but cannot authorize a later connection.
`ListAccessPolicy` decides read/share/unshare access. Grants are deduplicated,
sorted, and updated by a conditional single-document replacement, atomic in
that partition. Changes advance `UpdatedAt` monotonically, including under a
fixed clock, so the existing list and detail ETags reflect grant changes.

Connection authority comes from accepted relationship documents: both the
current verified Firebase email claim and its bound profile ID must match one
side, and the other bound profile must be active. Stored onboarding emails are
not authority. Query candidates are re-read and their ETags conditionally
validated before use. Impostors with the same email but a different profile ID,
and unsupported email changes, do not inherit access.

Recipient payloads reuse the existing wish-only projection: no reservation
state, reserver identity, owner ID, grant IDs or connection directory. The only
owner attribution is the connected owner's display name in discovery. Successful
discovery, settings and detail responses use `Cache-Control: no-store`.

## Revocation and lifecycle boundaries

After fetching wishes for a shared recipient, a conditional no-op replacement
of the list fences the read against a concurrent grant change or hide-first
deletion. If revocation wins before this fence, no wish payload is returned. Discovery uses the same
fence; stale query grants cannot resurrect access. These fences consume write
RUs and can cause safe transient 404/412 responses under contention. Discovery
queries can temporarily omit newly granted lists under Cosmos consistency.
Owner detail GETs retain their preexisting read-only store behavior: they do
not conditionally replace the list or mutate its Cosmos ETag.

A revocation cannot erase content already delivered, screenshots, or an
in-flight response whose fence completed before revocation. The recipient UI
rechecks on refresh, navigation return, app resume and reconnect. Already-open
shared content remains readable in memory while offline, including when the
app is backgrounded but remains alive (#40). The offline message is visible,
refresh/navigation/link actions are disabled, and no editing or reservation
actions are offered. There is no persistent offline storage.
Offline discovery retains the last delivered owner display names, not any
subsequent profile changes.

An online recheck hides content while pending or failed. A definite refusal
clears both displayed content and the offline snapshot. A failed request retains
the last successful snapshot in memory, so later offline detection still permits
reading it. If the network becomes unavailable during a recheck, only the last
successfully loaded content remains readable; late responses are discarded. Account changes,
sign-out and unreadable sessions clear all retained recipient content. Reconnect
forces revalidation, so revoked access clears previously loaded wishes.
Revocation cannot retract content already delivered to an offline device.
Existing owner offline read-only caching is unchanged. There is no live push
revocation or notification system; an already visible online screen can remain visible
until its next recheck.

Profiles, relationships and lists are in different containers. Active-profile
and connection checks are point-in-time, not atomic with a list grant/read.
Account deletion (#7) and identity reassignment/provider linking must coordinate
lifecycle and cleanup before public release. Connection checks and list
reads are not atomic across containers: a response already authorized before
removal can arrive afterward, and previously delivered data cannot be recalled.
