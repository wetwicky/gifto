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
internal acceptance transition binds both profile IDs and clears the pending
slots in one conditional replacement. Issue #11 must authorize acceptance
using the recipient's current verified claim and use this transition rather
than writing separate connection records. No acceptance endpoint or UI is
exposed by this change.

Inbound reads query by the verified email and project only the incoming slot.
For each authorized incoming slot, the API reads the sender's profile. It omits
the invitation if that profile is missing or not active; for an active profile
it returns only the display name from the profile, alongside the invitation's
sender email. The app uses that email when the name is unset. Profiles are
refreshed on each inbox reload, subject to Cosmos consistency, so a recently
deactivated profile may temporarily appear. No profile lookup endpoint or
connection-list screen is exposed. Each incoming invitation adds a profile
point read; large inboxes can therefore increase latency and database cost.
Cosmos query visibility follows the account's consistency configuration: across
API instances an invitation can take time to appear, and a recently accepted
invitation can temporarily remain visible. A stale query cannot recreate a
connected invitation: writes still use the conditional document transition.
Profile and relationship deletion, abuse reporting, email-change migration,
notification delivery and lifecycle policies remain separate work. There is no
new invitation rate limiter; public deployment needs an abuse-control policy.

Local development creates the container only when `Cosmos:CreateIfMissing` is
enabled, as with the existing stores. Other environments must provision
`relationships` with partition key `/id` before enabling these endpoints;
this change does not provision cloud resources.
