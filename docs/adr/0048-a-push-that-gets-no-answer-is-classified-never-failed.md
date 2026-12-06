# ADR 0048 — A push that gets no answer is classified, and its batch is never failed

## Status

Accepted — 2026-12-06 (W14 T5); holding a refused batch rather than dead-lettering it confirmed the same day. Amends ADR-0047 §4. W19 replaces the flat delays with the backoff and adds the 401 refresh.

## Context

ADR-0047 treated every exception from `GPSyncRemoteDataSource.push` the same: 30 s on, `push_failed`. That hides two cases that need a
different answer — a session the server no longer accepts, and a server that refuses the request or answers in a shape this build cannot
read — and gives the user nothing to show but "something went wrong". system-design §6.5 has the table (retryable: network, timeout, 5xx,
429; 401 refresh; 400 and 403 dead letter), written for one request per mutation.

Two facts shape the answer here:

- **postgrest keeps the HTTP status only when the body names no code of its own.** A PostgREST or Postgres error comes back as
  `PostgrestException(code: 'PGRST303')` or `'57014'`, the status gone. Classification reads the code first, the status second.
- **A thrown push is a batch-level outcome.** A refusal of one mutation's data is already an answer (`rejected`, ADR-0046) and is already
  dead-lettered. What throws is the request as a whole, before or after the server ran it.

## Decision

1. **`classifyPushError(Exception)`** in `core/sync/sync_push_error.dart` returns a `GPSyncPushError`: a kind, a `GPFailure`, and the
   short code stored in `last_error_code`.

   | Kind              | When                                                                                                                         | Failure                                         | Code                                          |
   | ----------------- | ---------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------- | --------------------------------------------- |
   | `retryable`       | `TimeoutException`, any `IOException`, 5xx, 429, `PGRST000`–`003`, SQLSTATE class 08, 40, 53, `55P03`, `57P0x`, `57014`, anything unknown | `GPTimeoutFailure`, `GPNetworkFailure`, `GPServerFailure`, `GPRateLimitedFailure`, `GPUnknownFailure` | `timeout`, `network`, `server_error`, `rate_limited`, `unknown` |
   | `unauthenticated` | 401, `PGRST301`–`303`, `42501` (the anon role has no EXECUTE; the function raises it with no caller)                          | `GPAuthenticationFailure`                       | `unauthenticated`                             |
   | `refused`         | 403, any other 4xx or PostgREST code, `22023` and `54000` from the function, `GPMalformedPushResponse`, `FormatException`     | `GPAuthorizationFailure` for 403, else `GPUnknownFailure` | `forbidden`, `refused`, `malformed_response` |

   A SQLSTATE is matched by class only when it is five characters, or HTTP 400–404 would read as class 40.
2. **No batch-level outcome settles a mutation.** Every kind sends the batch back to pending with its key, its attempt counted, and stops
   the cycle. Only the due time differs:
   - `retryable`: 30 s on (`retryDelay`).
   - `unauthenticated`: now, so the first cycle after a sign-in or a refresh sends it.
   - `refused`: 30 min on (`refusedDelay`, the §6.5 ceiling): the same request would meet the same refusal, and a server fix or an app
     update is what changes it.
3. **`GPSyncReport.failure`** carries the failure that stopped the cycle (null when it ran out of work), for the sync button to show.
   `GPServerFailure` is new: a 5xx is not "no internet connection".
4. **The log carries the stored code and the server's code or the exception's type**, never the message: a constraint message can quote
   the row (golden rule 9).

## Consequences

- A broken deploy (a missing function, a revoked grant, a changed answer shape) holds every queue instead of dead-lettering it. Nothing
  has to be resent by hand once it is fixed.
- A malformed answer may follow an applied push. Holding keeps the key, so the retry meets the row: a `create` is applied again, an
  `update` conflicts with itself until W18's `processed_mutations`. Failing it would have hidden a write the server has.
- `unauthenticated` costs one rejected request per trigger while signed out of a valid session. Cheap, and it needs no auth import in
  `core/sync`.
- A bare `http.ClientException` (a connection dropped mid-answer) is `retryable` under `GPUnknownFailure`: `http` is a dev dependency,
  so `lib/` cannot name the type. A socket failure is still `GPNetworkFailure`: `IOClient` wraps it in a `ClientException` that also
  implements `SocketException`.
- `Retry-After` on a 429 is not read: postgrest does not expose the headers. W19 uses the backoff.

## Alternatives rejected

- **Dead-letter the batch on 400 / 403 / malformed (system-design §6.5).** The table was written for one request per mutation, where a
  400 is that mutation's data. Here per-mutation refusals already arrive as `rejected`; a batch-level refusal is about the build and the
  server, and failing every mutation in it would need a manual resend of the whole queue.
- **Retry everything after 30 s.** A refusal would be resent 120 times an hour, each an attempt counted, and the user would see the same
  vague message as for a dropped connection.
- **Refresh the session and resend once on 401 here.** It needs an auth seam in `core/sync`; W19 adds it with the rest of the policy.

## How it is validated

- `sync_push_error_test.dart`: 32 cases covering every row of the table, and the log code (server code, else the type, never the message).
- `sync_engine_test.dart`: one test per kind (due time, stored code, `failure` in the report, sent again once due, key unchanged) and one
  that a constraint message never reaches the log.
- `sync_push_http_test.dart` (W14 T6): the same path end to end with only the HTTP server faked — a refused socket, an HTML 502 from the
  gateway, 503 `PGRST001`, 401 `PGRST303`, 404 `PGRST202`, 403 — so the codes above are the ones postgrest really throws.
- They bite: without the five-character check, four classifier cases fail; with one delay for all three kinds, two engine tests fail.
