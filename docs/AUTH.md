# Auth0 Sign-in Gate

BSI Customizer uses Auth0 for its native desktop sign-in. Discord OAuth is not
used for authentication. Discord Rich Presence and the optional Discord-backed
updater are separate product features and are unchanged.

## Authorization rule

The login card is presentation only. `AuthManager` verifies Auth0's live
`/userinfo` response and applies the configured allowlist; `Backend` independently
refuses protected operations until that check succeeds. A saved identity or a
visible/hidden QML element never grants access.

A policy must contain at least one of:

- `auth0.allowedSubjects`: exact Auth0 `sub` values, recommended when you need
  to bind access to one identity even if its email address changes.
- `auth0.allowedEmails`: email addresses that Auth0 reports as
  `email_verified: true`. Comparisons are case-insensitive.

If both are present, either match grants access. An unverified email does not
match the email list. The current identity and policy are checked on every
interactive sign-in and on every startup with a saved session.

A desktop executable can be modified by the person running it. This gate
protects normal product use; it is not a server-grade entitlement boundary.
Never put high-value secrets or server-side authorization decisions in this
client. Auth0 client IDs, domains and local allowlists are configuration, not
secrets.

## OAuth flow

1. The app creates a fresh PKCE verifier and random `state`, keeps the verifier
   in memory, and opens the Auth0 `/authorize` URL with the S256 challenge.
2. A loopback listener binds to `127.0.0.1:<redirectPort>` and handles
   `/auth/auth0/callback`. If the port cannot be opened, the login card offers a
   manual callback field. In either mode the full callback URL, including the
   matching `state`, is required.
3. The app exchanges the single-use code at `/oauth/token` using the client ID,
   exact redirect URI and PKCE verifier. It does not send a client secret.
4. The app calls Auth0 `/userinfo` with the access token. It uses the returned
   `sub`, `name`, `nickname`, `email`, `email_verified` and `picture`; no
   user-entered identity data is trusted.
5. Only a configured subject or verified email passes the allowlist. On a
   successful sign-in, the identity is written to a signed, machine-bound
   local session and the refresh token is protected for the current Windows
   user with DPAPI.
6. On the next app launch the saved refresh token is exchanged with Auth0 and
   `/userinfo` is queried again. The returned `sub` must match the saved
   subject and the current allowlist must still grant access. Network errors,
   expired credentials, a changed identity, or a removed allowlist entry keep
   the app locked.

The callback handoff expires after three minutes. Its `state` is validated for
both the loopback and manual paths. Bare authorization codes are not accepted
for completing a sign-in.

## Auth0 configuration

`auth.json` is gitignored. Start from [`../auth.example.json`](../auth.example.json)
and fill in the `auth0` object:

```json
{
  "auth0": {
    "domain": "your-tenant.us.auth0.com",
    "clientId": "YOUR_NATIVE_APPLICATION_CLIENT_ID",
    "scope": "openid profile email offline_access",
    "redirectPort": 43713,
    "allowedSubjects": [],
    "allowedEmails": ["you@example.com"]
  }
}
```

Use the Auth0 **Domain** (or a verified custom domain) without a URL path; the
application normalizes an optional `https://` prefix. The client ID is the
public client ID for an Auth0 **Native Application**. Do not add `clientSecret`.
The only supported endpoints are formed from that domain over HTTPS:

- `https://<domain>/authorize`
- `https://<domain>/oauth/token`
- `https://<domain>/userinfo`

`allowedSubjects` can use JSON string arrays or a comma/semicolon-separated
environment variable. Auth0 subjects are exact values such as `auth0|...` or
`google-oauth2|...`; do not include display names. `allowedEmails` may also be a
JSON array or a comma/semicolon-separated environment variable. Keep actual
production identities out of the committed template.

Development builds choose configuration in this order:

1. `ZLP_AUTH_JSON`, then `BSIC_AUTH_JSON` (whole JSON blob).
2. `BSIC_AUTH_FILE`, then `auth.json` next to the executable, then the app-data
   directory.
3. The build-time embedded blob, if present.

For development only, these per-field environment variables can override the
selected `auth0` object:

- `BSIC_AUTH0_DOMAIN`
- `BSIC_AUTH0_CLIENT_ID`
- `BSIC_AUTH0_ALLOWED_SUBJECTS`
- `BSIC_AUTH0_ALLOWED_EMAILS`
- `BSIC_AUTH0_REDIRECT_PORT`
- `BSIC_AUTH0_SCOPE`
- `BSIC_AUTH0_CONNECTION` (optional Auth0 connection name)

`BSIC_AUTH_FILE` selects a file. `ZLP_AUTH_JSON` is the existing build-secret
name kept for workflow compatibility; its value is now the whole Auth0
`auth.json` configuration. For release builds, `BSI_REQUIRE_EMBEDDED_AUTH=ON`
requires a valid `auth0` object with a domain, client ID and non-empty subject
or email allowlist, embeds it into the EXE and makes it authoritative. Runtime
files and environment variables cannot replace that release policy.

The config `scope` accepts spaces, commas or semicolons. The app always requests
`openid profile email offline_access`, adding any extra scopes from the config.
If you set `connection`, use the exact Auth0 connection name. Leave it empty to
show the tenant's enabled login connections.

## Auth0 Dashboard setup

1. Create an **Applications → Applications → Native** application.
2. Copy its **Domain** and **Client ID** into `auth0.domain` and
   `auth0.clientId`.
3. In **Application URIs → Allowed Callback URLs**, register this exact URL
   (or the same URL with the configured port):

   `http://127.0.0.1:43713/auth/auth0/callback`

   Use `127.0.0.1`, not `localhost`. The scheme, host, port and path must match
   the URI sent during the authorization-code exchange.
4. In the application's advanced OAuth settings, allow the Authorization Code
   and Refresh Token grants. Enable refresh tokens / `offline_access`; enable
   refresh-token rotation if desired. The app uses PKCE and never stores a
   client secret.
5. Add permitted identities to `allowedSubjects` or `allowedEmails`. If using
   the email list, configure Auth0 email verification and test that `/userinfo`
   returns `email_verified: true` for the account.
6. Copy the completed file to `auth.json` for a local development build, or
   store the whole JSON as the repository Actions secret `ZLP_AUTH_JSON` for an
   embedded release build. Never commit or paste the filled configuration into
   a public issue, pull request, or chat.

## Saved-session behavior

The local `session.json` is a tamper-evident, machine-bound identity hint. It
never opens the gate by itself. On Windows the refresh token is stored
separately in `auth0-refresh.dpapi` and protected with current-user DPAPI. The
older Discord credential file is discarded during migration; an old saved
identity is not accepted as an Auth0 session. Sign-out deletes both the saved
identity and the protected refresh token.

Auth0 must issue a refresh token for “Continue saved session” to work after a
restart. If no refresh token is returned or Windows secure storage fails, the
current verified run can continue, but the user must sign in again next time.

## Build and tests

A local Auth0 setup is not required to compile development builds:

```powershell
cmake -S . -B build -A x64 -DCMAKE_BUILD_TYPE=Release
cmake --build build --config Release --parallel
```

For a distributable single-file Windows executable, use the repository's
Windows x64/MSVC portable build (`BSI_BUILD_PORTABLE=ON`). Release workflows
also enable `BSI_REQUIRE_EMBEDDED_AUTH=ON` and therefore need the real Auth0
configuration in `ZLP_AUTH_JSON`.

The offline `--selftest` covers PKCE/S256, state parsing, Auth0 allowlist rules,
config precedence, the native backend gate, tamper rejection, sign-out and
Windows DPAPI storage. These tests do not perform a live Auth0 sign-in; verify
the dashboard callback and refresh-token settings with a real Auth0 tenant.
