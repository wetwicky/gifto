# Connection invitations

Invitations are delivered in the app, not by email. Both senders and recipients
need an active profile and a currently verified Firebase email claim. An existing
unverified account can request a verification email and recheck it from the
connections screen; an account without an email must first add and verify one
with its sign-in provider. No invitation is shown based on a profile's old
onboarding email or an unverified claim. The client refreshes its Firebase ID
token before each call; the API validates the token and checks its claims.

Emails are trimmed and lowercased, consistently with onboarding. This assumes
Firebase's account configuration provides one identity per verified email.
The app currently has no email-change workflow. Email changes, reassignment,
provider linking and Firebase token revocation need an explicit migration and
freshness design before they are supported. A signed ID token is not an online
revocation check, and can remain valid until its expiry. The API does not expose
whether an invited address is registered; the already-connected response is
limited to the caller's own connection.

## Atomic relationship state

`relationships` is a Cosmos container partitioned by `/id`. Its id is derived
from the unordered pair of normalized email addresses. Each document has two
independent directional invitation slots and one relationship status. Creates
are conditional on absence; changes and state-dependent duplicate/connected
results are conditional on the document ETag. Opposite-direction invitations,
acceptance, and connected checks therefore contend on the same document. The
acceptance transition binds both profile IDs and clears the pending slots in
one conditional replacement. Decline clears only the incoming slot, preserving
an opposite-direction invitation. Neither decision grants list access.
The recipient submits the sender email and the invitation's opaque id; a fresh
random id is assigned to each new slot so an old decision cannot act on a
later reinvitation. Existing slots without an id use a stable derived token.
Duplicate and conflicting decisions return the same not-found response as an
unavailable invitation. State-dependent responses validate the relationship
ETag, including when a point read is stale.

## Removing a connection

From **Manage connections**, either participant can confirm removal. The API
requires the connection profile ID and the version returned by
`GET /v1/connections`; `DELETE /v1/connections/{connectionId}?version=...`
conditionally resets the relationship and its invitation slots. Stale versions,
concurrent replacements and unavailable connections return 404; refresh before
retrying. A later invitation and acceptance create a fresh connection version.
Previous shares do not revive; see [list-sharing.md](list-sharing.md).
Existing reservations are not cancelled and remain manageable by their
reservers; see [wish-reservations.md](wish-reservations.md).

Relationship queries can temporarily miss candidates under Cosmos consistency,
and concurrent updates can produce a transient 404. Removing a relationship
does not physically delete old grant IDs. Access checks are point-in-time across
containers and cannot retract responses already authorized or delivered.
Older API instances do not enforce connection versions on grants. During a
rolling deployment, block the removal endpoint at the gateway until every
instance is upgraded; otherwise a reconnect can temporarily revive old grants
on an older instance. There is no application feature flag for this gate.

Inbound reads query by the verified email and project only the incoming slot.
For each authorized incoming slot, the API reads the sender's profile. It omits
the invitation if that profile is missing or not active; for an active profile
it returns only the display name from the profile, alongside the invitation's
sender email. The app uses that email when the name is unset. Profiles are
refreshed on each inbox reload, subject to Cosmos consistency, so a recently
deactivated profile may temporarily appear. No profile lookup endpoint or
public connection directory is exposed. Selective list sharing now exposes only
the caller's bound active connections in its owner settings; see
[list-sharing.md](list-sharing.md). Each incoming invitation adds a profile
point read; large inboxes can therefore increase latency and database cost.
Cosmos query visibility follows the account's consistency configuration: across
API instances an invitation can take time to appear, and a recently accepted
invitation can temporarily remain visible. A stale query cannot recreate a
connected invitation: writes still use the conditional document transition.
Both decision endpoints recheck the authenticated recipient's active profile
and verified email, then check that the sender profile is active. The sender
check is point-in-time and subject to Cosmos consistency. User profiles and
relationships are in different containers: a sender can be deactivated or
deleted after that check and before the relationship replacement. There is no
cross-container atomicity. Account deletion (#7) must coordinate profile
lifecycle and relationship cleanup before public release; this feature does
not implement that lifecycle. Profile and relationship deletion, abuse reporting, email-change migration,
notification delivery and lifecycle policies remain separate work. There is no
new invitation rate limiter; public deployment needs an abuse-control policy.

Local development creates the container only when `Cosmos:CreateIfMissing` is
enabled, as with the existing stores. Other environments must provision
`relationships` with partition key `/id` before enabling these endpoints;
this change does not provision cloud resources.
