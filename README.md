# RationalGrid Publishing Studio

A Phoenix LiveView workflow for turning RationalGrid source text into editable social media packages.

Use the [RationalGrid posting guidance](docs/posting-guidance.md) to plan, write, and review posts. The [publishing runbook](FUTURE_SESSION_GUIDANCE.md) covers production and recovery.

## Product flow

1. Find or import a RationalGrid grid.
2. Choose the questions, highlights, or longer answers worth sharing.
3. Choose an output format and destinations.
4. Edit every slide's headline and supporting text.
5. The browser lays out the text on canvas and saves the finished PNG frames.
6. Review and approve the accompanying post copy, then schedule it through Buffer.

The browser canvas is the only visual renderer. Phoenix plans and persists editable text, style choices, and slide order; it does not contain an SVG or server-side card renderer. For short-form video, FFmpeg packages the exact saved PNG frames into an MP4 without recreating their layout.

Generated videos include `priv/static/sounds/rationalgrid_theme.mp4` as an AAC soundtrack at 65% volume, looping to the selected frame duration with a short fade-in and a 1.5-second fade-out. The soundtrack content is part of the export cache key, so replacing the theme regenerates exports. A missing or unreadable theme stops export rather than silently producing a mute video.

## Development

```sh
cp .env.example .env
bin/dev
```

The app normally runs at `http://localhost:4002`. Run the complete verification suite with:

```sh
mix precommit
```

Important configuration:

- `RATIONAL_GRID_BASE_URL` — trusted RationalGrid origin; direct import URLs must use this origin.
- `RATIONALGRID_PROMOTION_API_TOKEN` — bearer token for RationalGrid's promotion API.
- `PEXELS_API_KEY` — optional attributed photo search.
- `BUFFER_API_KEY`, `BUFFER_VIDEO_API_KEY`, `BUFFER_TEXT_API_KEY` and the corresponding `BUFFER_*_CHANNEL_*` values — publishing destinations.
- `S3_BUCKET`, AWS credentials, and optionally `S3_PUBLIC_BASE_URL` — durable public media for Buffer.
- `STUDIO_BASIC_AUTH_USER` and `STUDIO_BASIC_AUTH_PASSWORD` — required in production while this remains a standalone application.

Local development can read these values from the ignored `.env` file. Production must provide them through the deployment environment.

## Client artifact boundary

Finished PNGs are posted to:

```text
POST /api/media-assets/:id/artifacts/:index
```

They are read from:

```text
GET /media-assets/:id/artifacts/:index
GET /media-assets/:id/artifact.mp4
```

`GridMediaManager.Promotion.ArtifactStore` is the storage boundary. It currently uses a configurable local directory (`:artifact_store_path`, default `storage/artifacts`). RationalGrid integration should replace this implementation with its object-storage service while keeping the canvas and campaign APIs unchanged.

## RationalGrid integration

The intended end state is for this workflow to live inside RationalGrid's authenticated Phoenix application:

- mount the studio routes inside RationalGrid's authenticated `live_session` and pass its `current_scope`;
- associate campaigns, media assets, and post drafts with the RationalGrid account or user;
- replace `RequireStudioAccess` with RationalGrid authorization;
- call the source context directly instead of making an HTTP round trip where practical;
- back `ArtifactStore` with RationalGrid's object storage;
- keep publishing credentials and Buffer reconciliation in server-side services.

The reusable seams are the content planner (`ShareCard` and `SlideSequence`), workflow orchestration (`Studio.Workflow`), client canvas hook, artifact store, and publishing contexts. The server stores content and state; the client owns presentation.

## Media and publishing notes

FFmpeg must be on `PATH` to create MP4s. A custom executable can be configured with `config :grid_media_manager, :ffmpeg_path, "/path/to/ffmpeg"`.

Buffer needs durable public HTTPS media, so production scheduling normally also needs S3-compatible storage. Editing a slide invalidates saved artifacts and published URLs; the user must save the new browser render before it can be scheduled.

## Engagement and results

`/results` stores the latest Buffer metrics matched by platform and external post ID to studio drafts. Opening Results refreshes data older than six hours. Refresh is read-only at Buffer. An explicit `sent` response reconciles a scheduled draft to published without deleting its media. Refreshes replace cumulative counters; they never add them together. Missing metrics remain unavailable. The table compares posts aged 72 hours to 90 days within a channel; totals are cumulative, not controlled experiments or equal-age comparisons. The table ranks measured actions per 1,000 impressions or views. The editor receives coverage counts and watch time relative to video duration where available. Zero exposure and unavailable action data are excluded from comparisons. Average watch time can exceed runtime with repeat viewing. Buffer's metrics API is experimental.

New captions tag RationalGrid links with `utm_source`, `utm_medium=social`, `utm_campaign=grid-ID` and `utm_content=asset-ID-angle`, preserving deep-link parameters and fragments. Measuring website visits or conversions still requires analytics on RationalGrid. Shorts descriptions explicitly identify their reference URL as non-clickable.

Autopilot refreshes metrics when the last successful matched-post sync is over six hours old, then includes channel-specific examples with clicks, saves, shares or comments in topic selection.

`Automation.queue_fill_plan/2` previews available slots and `Automation.fill_queues/2` submits them. Both use the [scheduling rules in the posting guide](docs/posting-guidance.md#review-and-schedule). A queue fill requires explicit draft approval or current Editor approval. Re-running skips drafts already scheduled or published. A plan can set `selection_details["audience_market"]` to `"uk"` or `"us"` to use that market’s local time. Unlabelled plans use the earliest available window. Queue filling starts no earlier than the next UTC day because the queue snapshot excludes posts sent today. `Social.PostingSchedule` implements the UK and US daylight-saving rules, including their different transition weeks.

## Performance-informed explorations

Open `/explorations` (the **Explore** navigation link) and connect RationalGrid. The
studio registers an OAuth public client against `https://rationalgrid.ai`, uses
S256 PKCE, validates state and issuer, and requests `grids:create`, `grids:read`,
`grids:append`, and `grids:visibility`. Choose **Reauthorize** on the Explore page to
update an existing connection. This standalone app has one shared studio connection, protected
by the existing studio access control; it does not provide separate user accounts.
Tokens are encrypted at rest with the endpoint secret key, and rotating refreshes
are serialized with a database lock. Keep `SECRET_KEY_BASE` stable across deployments.
Changing it requires reconnecting RationalGrid.

Ask the editorial desk for a proposal, or enter a question and rationale. The
proposal stores a snapshot of the performance evidence: source grid and draft IDs,
platform, sample size, post age, metric freshness, and both strong and weak examples.
The editorial model uses the existing `OPENAI_API_KEY` and `OPENAI_EDITORIAL_MODEL`
configuration. Missing performance data is treated as an editorial hypothesis.
Recommendations can also append a question to an existing private grid; the worker
checks the node and visibility against a fresh authenticated read before editing.

Choose **Generate private grid** to enqueue the bounded RationalGrid exploration.
The database stores the UUID and exact arguments before the first write. A supervised
worker polls every five seconds, follows operation progress, and reads every grid
page through MCP. It never uses the public promotion API for private content.
Completed grids appear for review; **Create campaign from this grid** imports the
canonical payload and links the campaign back to its proposal and evidence.
Subsequent studio posts remain traceable through that campaign's drafts and metrics.
No grid is published and no social post is scheduled by exploration generation.

Temporary transport failures back off, up to five attempts; **Resume request**
reuses the same UUID and arguments. Failed generation is terminal and preserves
its partial grid link. Reconnect or reauthorize when access expires or is revoked,
then explicitly resume the request. Disconnect revokes the remote refresh token
and erases local credentials; if remote revocation fails the UI reports how to
finish it in RationalGrid. Worker claims expire after five minutes if a process
crashes, so unfinished jobs survive restarts. MCP reads have a one-minute pagination
budget; incomplete reads are never imported.

For local server development, configure
`config :grid_media_manager, :rational_grid_mcp, base_url: "https://your-server"`.
The default is the production RationalGrid origin. Apply migrations before starting
the new worker (`mix ecto.migrate`). Integration tests use `Req.Test`, with the worker
disabled in test; run the complete suite using `mix precommit`.

## Saved weekly workflow

Open **Weekly desk** (`/weekly`) and choose the editorial direction and a date range
of up to seven days. **Prepare the weekly run** first refreshes account evidence and
checks actual queue vacancies. Full queues finish without generating new grids.
Otherwise the run prefers suitable public grids from the live promotion index that have not
already been imported. It checks public access before importing the exact grid through MCP.
A failed or empty catalogue request falls back to the local index. Where the catalogue
does not fit the brief, the run commissions new questions. It serialises new explorations,
plans the exact imported campaigns, and generates all six captions, an idea card,
a cover brief and three video beats in one structured model call per story. The editor chooses
a destination from the available answers. The weekly review shows the saved captions with
their final links and lets you open the selected passage. X receives a cover, an idea and a
participation card. LinkedIn and Facebook receive the cover and participation card.

Progress lives in `weekly_runs`, `weekly_stories` and `weekly_deliveries`, not temporary
scripts. The supervised worker uses database leases and a two-minute step limit.
Saved model output is applied without regenerating it after an interrupted step.
Production defects get one bounded correction attempt for that story; optional stylistic
preferences do not trigger repeated full-batch rewrites.

Choose **Render remaining media** once: the browser saves each package and advances
through the remaining stories automatically. Keep that browser open during rendering;
network generation continues without it. Saved frames are reused. Only after exploration
and media finish does the run ask for public grids. It verifies anonymous access rather
than relying on the linked owner's access. Failed generation is preserved; **Use saved
answers (partial grid)** explicitly accepts an incomplete source without restarting it.

Review or edit the actual package, then **Approve reviewed posts and fill Buffer queues**.
UTC test windows, draft IDs, body hashes and a media fingerprint are saved before sending.
Live vacancies and public access are checked again. An uncertain Buffer response enters
reconciliation: matching text and scheduled time can recover the remote ID, but an absent
or ambiguous match never triggers a blind second submission. **Resume saved run** checks
again; it does not resend an uncertain write. Completion requires matching every remote
post ID, text and scheduled time in the live queues.

The workflow protects existing queued posts and dates outside the selected range. Timing
is based on channel-specific cumulative observations, including sample sizes, post ages,
metric freshness, and weaker examples. It is an experiment, not a causal timing model.
A weekly time window needs at least five posts with measured actions and positive exposure,
including at least two posts with engagement. Eligible windows are ranked by the proportion
of posts with engagement. Otherwise the default window is used. The existing Results view remains the place to assess subsequent performance; equal-age
historical metric snapshots are a separate future improvement.

Apply migrations with `mix ecto.migrate` before starting the worker. Tests disable it with
`:weekly_worker_enabled`. No new posts are prepared or scheduled merely by opening the
Weekly desk. Proposed MCP and Studio improvements are specified in
[`docs/rationalgrid-mcp-editorial-spec.md`](docs/rationalgrid-mcp-editorial-spec.md).
