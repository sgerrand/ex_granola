# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
mix deps.get        # Install dependencies
mix compile         # Compile the project
mix test            # Run all tests
mix test test/granola/notes_test.exs:15  # Run a single test by file:line
mix format          # Format code
mix format --check-formatted  # Check formatting without modifying
```

## Architecture

Elixir HTTP client library for the [Granola API](https://docs.granola.ai/introduction) (`https://public-api.granola.ai/v1`).

**Entry point:** `Granola.new/1` returns a `%Granola.Client{}` containing a configured `Req.Request`. All public API functions accept this struct as their first argument.

**Module layout:**

- `lib/granola.ex` — `new/1` entry point, delegates to `Granola.Client`
- `lib/granola/client.ex` — `%Granola.Client{}` struct; wraps `Req.new/1` with base URL, bearer auth, and JSON decoding via `decoders: [json: &Jason.decode(&1, keys: keys)]`, where `keys` comes from the `:keys` option (`:atoms` default, `:strings` for open-ended payloads like audit events — atoms are never garbage collected)
- `lib/granola/params.ex` — builds query params and request bodies; warns about unknown options and encodes `Date`/`DateTime` as ISO 8601 in UTC and rejects `NaiveDateTime`
- `lib/granola/notes.ex` — `list/2`, `get/3`, `stream/2`, `delete/2` (trash), `delete_permanently/2` (its own function so that no option can trigger it by accident)
- `lib/granola/transcripts.ex` — `get/3`, `stream/3` page through one note's transcript; `delete/2` is permanent
- `lib/granola/audit.ex` — `list/2`, `stream/2` for the workspace audit log (Enterprise, separate API key)
- `lib/granola/search.ex` — `notes/2`, `transcripts/2`, `stream_notes/2`, `stream_transcripts/2`; POST with a JSON body, and a follow-up page sends only `cursor` and `page_size`
- `lib/granola/folders.ex` — `list/2`, `stream/2`
- `lib/granola/spaces.ex` — `list/2`, `stream/2`
- `lib/granola/transcript_imports.ex` — `create/2`, `get/2`; the summary is written in the background, so callers check `get/2`
- `lib/granola/webhook_endpoints.ex` — `create/2`, `list/1`, `update/3`, `delete/2`
- `lib/granola/webhooks.ex` — receiving side: `verify_and_parse/4`, `verify/4`, `parse/1`, `event_types/0`
- `lib/granola/webhooks/signature.ex` — Standard Webhooks HMAC-SHA256 verification (`verify/4`, `sign/4`); no HTTP, no `Client`
- `lib/granola/webhooks/event.ex` — `%Granola.Webhooks.Event{}`; decodes delivery payloads with **string** keys (never atoms — payloads are remote input)
- `lib/granola/paginator.ex` — shared cursor pagination behind every stream function; raises on error, as a stream cannot return one
- `lib/granola/id.ex` — escapes resource IDs before they go in a URL path; use it for every `/{id}` endpoint
- `lib/granola/response.ex` — turns every `Req` result into `{:ok, body}` or `{:error, exception}`; use it for every endpoint
- `lib/granola/error.ex` — `%Granola.Error{}` exception for an error response; network failures stay as the `Req` exception

**HTTP layer:** Uses [`req`](https://hexdocs.pm/req) (~> 0.7). The floor is 0.7 for two reasons: `:decoders` (used in `client.ex`) only exists from 0.6.0, and every release up to and including 0.6.0 is affected by GHSA-655f-mp8p-96gv. `jason` is a direct dependency because the decoder calls it — do not rely on `req` pulling it in, since `req` 0.8 drops it. `plug` is a test-only dependency required by `Req.Test`.

**Testing:** Tests use `Req.Test` stubs (no real HTTP). Pass `plug: {Req.Test, __MODULE__}` in `Granola.new/1` to wire the stub. JSON fixtures live in `test/support/fixtures/`.

**API summary:**

- `GET /v1/notes` — list notes with optional `created_before`, `created_after`, `updated_after`, `folder_id`, `space_id`, `cursor`, `page_size` filters
- `GET /v1/notes/{note_id}` — get a single note; pass `include: :transcript` for full transcript
- `GET /v1/notes/{note_id}/transcript` — transcript in pages, with optional `from_time`, `cursor`, `page_size` (max 100); needed when get note returns `413`
- `DELETE /v1/notes/{note_id}` — moves to the trash; `permanent=true` deletes for good
- `DELETE /v1/notes/{note_id}/transcript` — always permanent
- `GET /v1/audit` — list audit events with optional `action`, `occurred_before`, `occurred_after`, `cursor`, `page_size` filters; ordered by `collected_at` newest first
- `POST /v1/notes/search`, `POST /v1/notes/transcripts/search` — keyword search; the last page's `completion_status` is `exhausted` or `incomplete`
- `stream/2` — lazy `Stream` that auto-paginates via cursor
- `GET /v1/folders` — list folders with optional `cursor`, `page_size`
- `GET /v1/spaces` — list spaces with optional `cursor`, `page_size`
- `POST /v1/transcript-imports` — returns **201** for a new note, **200** if already imported or skipped as a duplicate
- `GET /v1/transcript-imports/{note_id}` — import status
- `POST /v1/webhook-endpoints` — returns **201**; `signing_secret` is returned once only
- `GET /v1/webhook-endpoints`, `PATCH`/`DELETE /v1/webhook-endpoints/{id}`

The full OpenAPI spec is at `https://docs.granola.ai/api-reference/openapi.json`.

**Webhook deliveries** follow [Standard Webhooks](https://www.standardwebhooks.com): headers `webhook-id`, `webhook-timestamp`, `webhook-signature` (`v1,<base64>`); HMAC-SHA256 over `"{id}.{timestamp}.{raw body}"` keyed with the base64-decoded secret (minus the `whsec_` prefix). Verify the raw body before decoding. Retries reuse `event_id`, so consumers should dedupe on it.
