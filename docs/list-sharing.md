# Selective wishlist sharing (#12)

Built on draft #64 at `4064db1992759850c7a41c4a66efa27b678312c8`,
whose live parent is #63 in native stack 65. This checkout does not change
the stack or publish a PR.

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

**#16's acceptance criteria are fully covered by this recipient journey:**
a connected recipient can discover and open the shared Noël list and see names,
notes and links, without seeing unshared lists. This is necessary recipient UX
for #12, not a separate issue mutation or a claim about reservations (#19).
Connection removal (#13) is not implemented.

## API and storage

- `GET /v1/connections`: the caller's active, verified-email-bound connections;
  only stable profile IDs and display names, never email addresses.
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
  then point-reads and authorizes every candidate.
- `GET /v1/lists/{listId}` now also permits explicitly granted connected
  recipients. Owner writes remain owner-only. Unauthorized, ungranted, revoked,
  malformed, unknown and deleting lists return the same 404.

No new container, dependency or data migration is needed. Existing `Grants`
holds stable profile IDs on the list document in its `/listId` partition.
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
state, reserver identity, owner ID, grant IDs or connection directory. Successful
discovery, settings and detail responses use `Cache-Control: no-store`.

## Revocation and lifecycle boundaries

After fetching wishes, a conditional no-op replacement of the list fences the
read against a concurrent grant change or hide-first deletion. If revocation
wins before this fence, no wish payload is returned. Discovery uses the same
fence; stale query grants cannot resurrect access. These fences consume write
RUs and can cause safe transient 404/412 responses under contention. Discovery
queries can temporarily omit newly granted lists under Cosmos consistency.

A revocation cannot erase content already delivered, screenshots, or an
in-flight response whose fence completed before revocation. The recipient UI
rechecks on refresh, navigation return, app resume and reconnect; it clears old
content before refreshing and on failure/404, offline, backgrounding, and account
change. Late responses from a former account/offline generation are discarded.
Recipient wishes are not persisted or retained as an offline cache. Existing
owner offline read-only caching is unchanged. There is no live push revocation
or notification system; an already visible online screen can remain visible
until its next recheck.

Profiles, relationships and lists are in different containers. Active-profile
and connection checks are point-in-time, not atomic with a list grant/read.
Account deletion (#7), identity reassignment/provider linking and future
connection removal (#13) must coordinate lifecycle and cleanup before public
release. This work does not introduce an identity or authorization bypass to
pretend those stories exist. Removal followed by reconnect must define whether
old grants are cleared; this feature does not promise automatic cleanup.

Reservations (#19) have no creation API yet. Revocation therefore does not
implement reservation cancellation. Future reservation writes must use the
list's current access snapshot and an atomic list-partition operation/fence
against revocation and deletion; a pre-read connection/grant check alone is
insufficient. This change neither reads nor discloses reservation documents.

## Verification and rollback

Focused API tests cover owner, Marie-only, Alex-connected-but-ungranted,
unconnected, revoked, unverified and misbound identities; owner-only mutations;
duplicate and competing grants; stale discovery; revocation during wish reads;
orphan revocation; and deleting lists. Cosmos integration tests cover scoped
grant/connection queries and cross-instance conditional revocation fences.
UI/client tests cover selective grant/revoke, localization, labelled switches,
expanded/RTL layout, conflict handling, duplicate suppression, discovery and
detail links, failed/offline refresh and stale account responses.

Local Cosmos is unavailable at `localhost:8081`; CI provisions the emulator.
The full local feasible API command excludes `Cosmos*` and
`OnboardingEndpointTests` (the latter also use the emulator). No tests are
disabled or weakened. NuGet restore reports NU1900 because the environment's
vulnerability-data feed is unreachable; dependency manifests/locks are unchanged.

Rollback is a revert of the dedicated commit, without changing parent #64.
Existing owner-only code will ignore stored grants and hide recipient access.
Before re-enabling a later sharing build, explicitly decide whether to clear
those grants; reverting code does not erase delivered content or persisted
sharing intent. No deploy, merge, push, issue mutation or stack update was done.
