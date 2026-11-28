# Auth0 Sign-in Implementation Guide

This note complements [`AUTH.md`](AUTH.md) for changes to the native Auth0 gate.
Discord is not an authentication provider in this application; the Discord
Rich Presence and updater features are separate and stay outside this gate.

## Security invariants

1. **Backend remains authoritative.** Keep `Backend::actionsLocked()` and the
   native bridge guard. QML visibility, renderer state, saved identity, and
   disabled buttons are not authorization.
2. **Require a configured allowlist.** Match the current Auth0 `sub` exactly,
   or match a case-insensitive email only when the live `/userinfo` response
   says `email_verified` is true. Never default to “any authenticated Auth0
   account”.
3. **Revalidate every saved session.** Exchange the protected refresh token,
   retrieve `/userinfo`, require the same `sub` and configured Auth0 domain,
   then apply the current allowlist. Never authorize from cached claims.
4. **Keep PKCE and state.** Generate a fresh verifier and high-entropy state
   for each attempt, send only the S256 challenge to Auth0, and require the
   matching state before code exchange on both loopback and manual callback
   paths. Keep the verifier in memory and enforce the handoff expiry.
5. **Never ship a client secret.** Auth0 uses a Native Application / public
   client and Authorization Code + PKCE. `clientId` is public; a client secret
   embedded in an EXE would not be secret.
6. **Protect refresh tokens.** Windows DPAPI stores the refresh token for the
   current user. Do not log callback URLs, authorization codes, access or
   refresh tokens, client secrets, or the raw auth configuration.
7. **Persist refresh-token rotation before another request.** Save a rotated
   credential immediately. If secure storage fails, authorize only the current
   live-verified run; do not claim the session can resume after restart. Clear
   both identity and token on sign-out or a definitive credential/policy
   failure.
8. **Bind sessions to provider and issuer.** A saved identity must identify
   provider `auth0` and the configured Auth0 domain. Old provider sessions must
   not be sent to the Auth0 token endpoint.
9. **Be honest about the threat model.** Local checks deter normal unauthorized
   use but cannot stop a determined owner from patching a desktop binary.
   Sensitive entitlements require a trusted service-side check.
10. **Keep tests deterministic and offline.** Cover success and rejection
    cases for config, state, allowlist and backend guards without making a real
    Auth0 request. Report live tenant setup separately from unit-test results.

## Flow / source map

- `src/core/AuthManager.cpp` builds `https://<domain>/authorize`, exchanges at
  `/oauth/token`, and verifies the current profile at `/userinfo`.
- `src/core/AuthManager.h` exposes only Auth0 gate actions to QML.
- `src/core/SessionStore.cpp` signs and binds the identity and stores the
  refresh credential with DPAPI on Windows.
- `src/core/Backend.cpp` and `src/chromium/WebBridge.cpp` enforce the gate for
  native operations.
- `src/qml/LoginGate.qml` is presentation, including a full callback URL
  fallback that preserves and validates `state`.
- `auth.example.json` and `docs/AUTH.md` define the setup contract.
- The Auth0-focused section in `src/selftest.cpp` covers offline regression cases.

## Safe review checklist

Before changing authentication, trace initial sign-in and saved-session
revalidation. Review canceled login, a mismatched/expired state, malformed
callback, invalid code, rotated refresh token, rejected refresh token, network
failure, changed Auth0 domain, changed subject, unverified email, removed
allowlist entry and sign-out. Preserve the fail-closed path in both the
interactive and saved-session flows. Do not add arbitrary callback hosts,
client secrets, a “skip auth” switch, or a local allow-all fallback.
