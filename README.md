# To

A small shared to-do app for Nicole and Will. Phoenix LiveView, SQLite, Oban,
Google sign-in, and an installable PWA. LiveView UI with form recovery for checkmarks.

## Development

Requires Elixir 1.18+, Erlang/OTP 27+, a C compiler, Node.js, and pnpm 12.6.0. Setup installs Chromium for E2E.
In the prepared Codex cloud snapshot, first source `/workspace/.toolchain/activate`.
Use the existing checkout; cloud tasks are already isolated, so no worktree is needed.
The snapshot uses OTP 27.3.4.10, which fixes an HTTP header bug that prevented
Hex downloads through the cloud proxy. Setup uses Hex directly, with TLS,
registry signature, and package checksum verification enabled.

```sh
bash scripts/setup.sh
APP_DEV_LOGIN=true mix phx.server
```

For new worktrees, use `bash scripts/setup.sh` as the install/setup script.
The script runs the standard Phoenix `mix setup`, then installs Playwright for
E2E tests. For development without E2E tests, `mix setup` alone is enough.
Install the required runtimes, Hex, and Rebar once on the machine.
No PostgreSQL or Docker service is needed.
Each worktree has its own database. To run multiple development servers, give
each a different port, for example `PORT=4001 APP_DEV_LOGIN=true mix phx.server`.

Google Tasks sync is disabled by default in local development, including queued
retries from an existing development database. Local edits and deletions stay local.
Set `APP_GOOGLE_SYNC=true` only to opt into real Google sync; this also resumes
pending sync jobs. Production sync and the E2E Google simulation remain enabled.

The explicit development login option provides Nicole/Will links without Google
credentials. It is absent from production builds. Normal Google sign-in requires
all five OAuth settings below. `mix setup` is also available on a standard machine.

Component hooks and styles are colocated in HEEx using LiveView 1.2. `app.js`
imports the generated hook and CSS manifests and starts LiveSocket; `app.css`
contains shared element defaults. `ToWeb.ColocatedCSS` extracts styles without
rewriting selectors; component styles use their existing classes and IDs.
Compile before bundling assets so LiveView can generate both manifests.

## Behavior

- Shared named lists; the first is **To do**.
- Each browser/PWA remembers its last open list in `localStorage`, separately for
  each signed-in person. Launching the app or returning from settings restores
  that list; explicit links and browser history take precedence. Deleted saved
  lists fall back to the first remaining list. Blocked browser storage leaves
  explicit links usable but cannot remember a selection across launches.
- Drag a list tab before or after another tab to change the shared order.
  On touchscreens, hold the tab briefly until it dims and gains an outline,
  then drag it. Moving before the hold completes scrolls the bar normally;
  tapping a tab still opens it.
  The order is saved in the database and updates all connected browsers. New
  lists append at the end; rearranging tabs does not change the Google import
  destination, which remains the oldest remaining list. There are no keyboard
  shortcuts for reordering.
- The list bar scrolls horizontally with its scrollbar hidden. Lists with no
  edits in the last 30 days are kept intact in the collapsed **Inactive lists**
  menu. Opening a list does not make it active. Renaming it or creating,
  editing, completing, moving, deleting, or reordering its tasks returns it to
  the main bar for both people. Changing tab order does not count as a content
  edit. Existing lists start with their most recent list or task edit timestamp.
- Delete list asks for confirmation and removes all its active and completed
  tasks for both people, cancels reminders, and queues deletion of their Google
  copies. The last remaining list cannot be deleted.
- Typing outside another control focuses quick entry. Starting a todo opens a
  native dialog anchored to quick entry, keeping the title's position and height.
  List tabs remain visible above it; the dialog covers all todos below it down
  to the bottom of the screen. Add/Save sits beside the title, and
  the title requests a Done keyboard action on phones. Enter saves from the
  title; Shift+Enter focuses the description. Escape, Cancel, or clicking outside
  the form collapses the details and keeps the draft; resuming typing opens it again.
  The plus beside a group opens the same dialog with that group filled in.
- Each row's pen button opens its saved details in the same dialog.
  Save (or Enter from the title) applies changes; Escape, Cancel, or clicking outside
  the form discards edits and returns focus to the row. Any unfinished new-task draft is kept separately.
  Click a task's title or description to edit inline; blur or Enter saves.
  Enter from a title focuses quick entry; Shift+Enter focuses its description.
  Shift+Enter in a description adds a line. Empty descriptions have no placeholder.
  The checkbox toggles completion. The trash icon opposite Cancel in the edit dialog
  deletes immediately and returns focus to quick entry.
  Clearing a title and leaving the field also deletes;
  tasks with a description, date, assignee, group, or completion require confirmation
  when deleted by clearing the title. Cancel restores the title.
  The assignee circle opens the native selector, and clicking the date opens the
  native picker. Dates display compactly as **May 3**, adding the year when it differs from
  the current year; the full date remains in the picker and hover tooltip. Undated tasks show only a
  calendar icon. Assignees show W or N in an outlined circle; unassigned tasks
  show the same circle empty.
  Drag from a task's checkbox to a group to change its group, or outside the group
  into the shared ungrouped tasks section or onto the current list link to ungroup it.
  Drop above or below another task in the same group with the same due date
  (including two undated tasks) to reorder them. The insertion line shows the
  target position, with the same dashed outline used for other drop targets.
  Manual order is shared and saved in the database; dragging
  across different due dates cannot override date ordering. New tasks and tasks
  moved to a different date/group/list append within their new date range.
  Drop on another list link to move it to that list and clear its group, preserving
  the task's other details. With the checkbox focused, Alt+Up/Down moves between
  groups; Alt+Left/Right moves between lists. Tasks still sort by due date.
- Your initial in a circle opens a separate settings page with sign-out. The list-name form stays hidden until
  you click the plus beside the lists. Controls share one compact row on phones,
  with the description immediately below the title.
  A pen beside the active list opens its name for editing. Save renames the list
  for both people; Cancel or Escape discards the change. The trash icon in that
  dialog deletes the list after confirmation and is hidden for the last list.
  List editing uses `/lists/:id/edit`; task dialogs use `/lists/:id/tasks/new`
  and `/lists/:id/tasks/:task_id/edit`. These are live patches of the same list.
  Browser Back (including mobile back-swipe) closes a dialog; Forward reopens it.
  Back keeps a new-task draft but discards unsaved edits to existing tasks or lists.
  Save and Cancel close without adding a separate history entry. Direct dialog
  links and reloads work; Cancel from a direct link returns to its list.
- Tasks have a required title and optional description, date-only `due_on`,
  assignee Nicole or Will, and a plain-string group (`nested_under`).
- Ungrouped tasks appear before named groups. Within each section, overdue tasks and
  dates within the next 30 days precede undated tasks; dates more than 30 days away
  follow undated tasks. Groups stay together, ordered by their earliest deadline,
  with creation time/id breaking ties;
  each group's tasks use the same deadline ordering. A horizontal rule separates
  the non-empty deadline sections within each group. Equal dates use manual
  position, then creation time/id. Reordering tasks does not reorder their groups.
  Dates outside the current UTC year include the year. Dates on incomplete overdue
  tasks use dark orange, with a lighter shade in dark mode. Undated tasks use the
  same saved integer position as dated tasks.
- Group names save after a pause or on blur. A collision opens a merge-or-rename
  dialog. Clearing a name ungroups its tasks.
- Tasks completed today remain in place until midnight in America/Los_Angeles,
  then move into a collapsed **Completed** section at the end of their original
  list. Open lists schedule one refresh for the next midnight, including daylight
  saving changes; opening a list also recalculates the section. There is no minute
  polling. Reopening restores the task to its group and deadline order; completing
  again keeps it in place until the next midnight. Tasks are not deleted.
- The edit dialog shows who created a task and when, plus the last editor, time,
  and changed fields. Times use 24-hour America/Los_Angeles time with the timezone.
  One `last_changed_fields` column is overwritten on each real edit; cancel and
  unchanged saves preserve the existing metadata. Older tasks show their last
  update without a changed-fields list; matching creation/update timestamps omit
  the update line. The updater's name is omitted when they also created the task.
  No version-history table.
- Google sync is **one way**: eligible assigned, dated tasks from every app list
  go to that person's existing default Google Tasks list. App lists are not
  created in Google Tasks. Completion, edits, reassignment, deletion,
  and removal of eligibility update/remove the copy. Google edits are not imported.
  Saves succeed when the local database transaction commits; Google work happens
  afterward. Group/list moves and changes to tasks with no Google copy or export
  eligibility do not queue sync work. Unchanged Google payloads make no API calls.
  Pending work and successful syncs stay silent. A message below quick entry shows
  Google failures and automatic retries, and clears when recovery succeeds.
- Settings has **Import Google Tasks** to copy incomplete tasks from your default
  Google list into the default app list (the oldest remaining list), assigned to you.
  Undated tasks are included. Incomplete subtasks become bullets in their parent's
  description, preserving existing notes. Importing does not modify Google.
  Chat tasks assigned to the signed-in person are included; both people must
  import separately. Unassigned Chat tasks are unavailable through the Tasks API.
  Imported tasks remain linked to their originals: deleting them here also
  deletes the original task, including its Chat task.
  You can repeat it to pick up new tasks; Google IDs prevent duplicates even
  after local edits, reassignment, or deletion. Existing app exports are skipped,
  and re-importing never updates existing tasks from Google.
- Assigned tasks get a day-before push at each person's configurable reminder
  time, using each subscribed browser's timezone. Unassigned tasks have no reminder.
  Rescheduling/completion cancels obsolete jobs; already elapsed reminders are skipped.
- Creating a task assigned to the other person sends a push to their subscribed
  browsers, even without a due date. Self-assigned and unassigned tasks stay silent;
  edits and imports do not send assignment notifications. Delivery runs after the
  task commits. Missing or expired subscriptions and delivery failures show an error
  to the creator while keeping the task saved.
- Completing a task created by the other person and assigned to you sends a push
  to its creator. Reopening, self-completion, and unassigned tasks do not notify.
- Checkboxes update natively; strike-through reflects server-confirmed completion.
  LiveView automatically recovers the checkbox forms after reconnecting while
  the page remains open. Recovery saves only
  changes from the last server-rendered state, preserving untouched checkboxes and
  other task fields. Closing, reloading, or navigating away discards unsaved changes.
  Offline task creation and editing are not supported.
- A dropped connection preserves the live form through LiveView recovery. Closing
  or reloading the page does not promise draft recovery. Concurrent edits use the
  last saved values; there is no conflict-resolution interface in this first pass.

## Pebble Index setup

1. Open **Town Settings → Pebble & Shortcuts → Generate token**.
2. In **Pebble Index settings → MCP & Tool Settings → MCP Servers**, add `Town`
   at `https://town.fly.dev/mcp`, choose **Streamable**, and paste the complete
   `Bearer …` value into **Authorization**.
3. Add Town to **Default MCP Sandbox**, keep **Hold & Talk → Index agent**, and
   use **Cloud LLM** (or **Cloud LLM with Local fallback**). Disable the Google Tasks
   integration in Pebble so task and reminder requests go to Town. Keep your normal
   notes integration enabled. Try “Add butter to Groceries” and “Remind me to call
   the plumber tomorrow.” If Pebble offers a server Description, enter “Town shared
   tasks, reminders, and shopping lists. Use add_task for list items; keep normal notes.”

Each person has one token, shown once and stored as a SHA-256 hash. It has no
automatic expiry; replace or revoke it in Settings. Replacement requires updating
Pebble and any Shortcuts using it. This connection needs internet, without Home
Assistant or a VPN.

`list_lists` returns all shared lists, the default list ID, and today's date in
America/Los_Angeles. `add_task` accepts a list ID, title, and optional description,
date (`YYYY-MM-DD`), assignee, and group. The assistant uses the default list when
none is named and asks about ambiguous names. The token owner is the creator;
“remind me” tasks are assigned to them, other tasks only when requested. Town
supports dates and day-before notifications, not exact-time reminders; the assistant
should ask before substituting a dated task. Existing sync, reminders, and live updates
apply. Notification failures return a warning after saving. Retrying an addition
after a lost response can create a duplicate; check Town before repeating it.

The stateless endpoint supports MCP `2025-03-26`, `2025-06-18`, and `2025-11-25`.
Run `pnpm test:e2e test/e2e/pebble.spec.js` for browser traces and screenshots in
`artifacts/e2e/`. Actual ring recordings still need device verification.
See [Pebble's MCP documentation](https://developer.repebble.com/index-01/mcp/).
After a server update, reconnect it in Pebble or allow its five-minute tool cache
to expire. For device verification, repeat the examples above, check the items in
Town, then record an ordinary note and check it still uses the notes integration.

## JSON API and Siri Shortcuts

The JSON API and Pebble MCP share the same token, validation, task creation,
notifications, sync, and live updates. Send `Authorization: Bearer …` with every
request. Existing Pebble tokens work without replacement.

- `GET /api/lists` returns `{"lists":[{"id":123,"name":"Groceries"}]}`.
- `POST /api/tasks` takes a JSON object with `list_id` (integer), `title`, and
  optional `description`, `due_on` (`YYYY-MM-DD`), `assignee` (`Will` or `Nicole`),
  and `group`. The token owner is the creator; omit `assignee` for an unassigned task.
- A saved task returns HTTP **201** and
  `{"task":{"id":456,"list_id":123,"title":"Butter"},"warning":null}`.
  A notification failure still returns **201**, with a warning describing the saved task.
- Errors return an `error` message: **401** for invalid credentials, **404** for
  a missing list, or **422** for invalid task data (with `fields` for field errors).
  Only a successful response confirms a save. Retrying after a lost response can
  create a duplicate; check Town before repeating it.

Create a shortcut per frequently used list, for example **Town groceries**:

1. Add **Ask for Input** (Text), with the prompt **What should I add?**
2. Add **Get Contents of URL** for `https://town.fly.dev/api/tasks`, using **POST**
   and a **JSON** request body with the fields below. Replace `123` with the
   list's ID from its Town URL (`/lists/123`); set `title` to the Ask for Input
   variable rather than literal text. Headers: **Authorization** = the complete
   `Bearer …` value from Settings. You can also discover list IDs with `GET /api/lists`.

   ```json
   {
     "list_id": 123,
     "title": "ASK FOR INPUT"
   }
   ```

3. Get `task` from the response dictionary, then `id`. Use **If** to
   speak **Added** only when `id` has a value; otherwise report failure.
4. Say **“Hey Siri, Town groceries”**, then answer **“Butter.”** Check Town before
   repeating an addition after a network error, since its response may have been lost.

Each person should use their own Town token so additions have the correct creator.
The same token can serve Pebble and Shortcuts; replacing it requires updating both.
Siri runs the named shortcut and then asks for the item text, which becomes the
task title. The API does not enable a single spoken command with variable text;
that requires native Siri app integration. Town remains a PWA, with no additional
server or Home Assistant needed.
See Apple's [Siri](https://support.apple.com/en-mt/guide/shortcuts/apd07c25bb38/ios)
and [HTTP request](https://support.apple.com/en-mt/guide/shortcuts/apd58d46713f/ios) guides.

## Google and push setup

For local development, put the variables below under `[env]` in
`mise.local.toml` in the project root (ignored by Git). Use TOML assignments
such as `GOOGLE_CLIENT_ID = "your-client-id"`. Mise loads it automatically:

```sh
mise trust mise.local.toml
mise exec -- mix phx.server
```

If mise is activated in your shell, you can run `mix phx.server` directly.
Production should supply the variables through the hosting provider's secrets
and environment settings.

Create a Google OAuth **Web application**, enable Google Tasks API, and add the
exact callback URL to its authorized redirect URIs. For localhost it is normally
`http://localhost:4000/auth/google/callback`; production uses your HTTPS host.
Allowlist both Google accounts as test users if the consent screen is in testing.
Google testing-mode refresh tokens may expire after seven days with Tasks scopes.
Each person signs in separately and grants Tasks access.

App sign-in uses a persistent cookie lasting 400 days, renewed on authenticated
page loads. It survives browser restarts and deployments, provided the hostname
and `SECRET_KEY_BASE` stay the same. Existing signed-in browsers receive the
persistent cookie on their next page load. Signing out clears it.

Google Tasks access is separate from app sign-in. To remove the testing-mode
seven-day expiry, change the Google Auth Platform audience's publishing status
to **In production**, then reconnect each Google account to obtain fresh tokens.
Google permits personal-use apps with a few known users to remain unverified;
the consent screen may still show an unverified-app warning. See
[Google's audience settings](https://support.google.com/cloud/answer/15549945) and
[personal-use verification exception](https://developers.google.com/identity/protocols/oauth2/production-readiness/sensitive-scope-verification#exceptions).
Clearing browser data, a changed signing secret, or revoked Google access can
still require signing in or reconnecting.

| Variable | Purpose |
| --- | --- |
| `GOOGLE_CLIENT_ID` | OAuth application ID |
| `GOOGLE_CLIENT_SECRET` | OAuth secret; supply securely |
| `GOOGLE_REDIRECT_URI` | Exact authorized callback URL |
| `NICOLE_GOOGLE_EMAIL` | Nicole's allowed Google email |
| `WILL_GOOGLE_EMAIL` | Will's allowed Google email |
| `VAPID_PUBLIC_KEY`, `VAPID_PRIVATE_KEY` | Matching Web Push key pair |
| `VAPID_SUBJECT` | Contact URI, such as `mailto:you@example.com` |
| `SECRET_KEY_BASE` | Stable production cookie/token encryption secret |
| `DATABASE_PATH` | Production SQLite file on persistent storage |
| `PHX_HOST` | Production hostname |

Generate VAPID keys using `ExNudge.generate_vapid_keys/0` and supply them securely;
never commit secret values. Refresh tokens are encrypted using `SECRET_KEY_BASE`,
which must be retained across deployments. Notification permissions are requested
only after a click. On iOS 16.4+, install the PWA on the Home Screen and open it
there first. Real device delivery requires HTTPS, valid VAPID keys, and consent.

Server network access needs `oauth2.googleapis.com`, `openidconnect.googleapis.com`,
`tasks.googleapis.com`, and the browser's push provider (Apple, Google, or Mozilla).
The browser opens `accounts.google.com` for login. Codex development credentials
are separate from production Fly secrets.

## End-to-end verification

```sh
pnpm test:e2e
```

The household test covers editing and offline recovery on desktop
and mobile, shared ordering and per-client preferences, and browser restart and
sign-out. A separate test covers inactive lists and reactivation across clients.
Named steps identify each scenario, and related checks reuse sessions,
tasks, and helpers. Playwright keeps traces from closed browser contexts,
including each browser restart, in the same report.

The runner starts a real Phoenix server with a separate disposable SQLite database
and local OAuth/Google Tasks/push boundary simulations. It exercises LiveView,
Ecto, durable Oban jobs, shared browser sessions, scheduling, and the real
ExNudge encryption/VAPID/HTTP path against a local simulated push provider. It never sends
real Google tasks or notifications. Browser traces, screenshots, and an HTML report
are saved under `artifacts/e2e/`; reproduce by rerunning the command. The generated
unit tests were omitted. The suite does not establish real Google consent or iOS
push delivery; those require configured accounts/devices.

## Deployment

Codex cloud runs the app directly; it does not need a nested container. Fly uses
an OCI image to supply its VM filesystem. The Dockerfile is deployment packaging
and builds an Alpine/musl release. Both build and runtime stages must
remain compatible. `fly.toml` assumes one always-on machine with `/data/to.db` on
a volume; sleeping would delay reminder jobs. Before deploying, choose an available
app name/region, update `PHX_HOST`, create the `to_data` volume in that region, and
set the variables above with `fly secrets`. Generate `SECRET_KEY_BASE` with
`mix phx.gen.secret`. Deploy a single machine (`fly deploy --ha=false`). Startup
runs migrations through the existing Ecto migrator.

One machine means no automatic database failover. Configure and test SQLite-aware
backups that include the WAL, or use SQLite's online backup API; copying only the
live `.db` file is insufficient. A Fly volume is not a backup.

Production is deployed at `https://town.fly.dev` in `sjc` with one 512 MB machine
and a 1 GB `to_data` volume. Google OAuth must authorize
`https://town.fly.dev/auth/google/callback`. Credentials and the stable
`SECRET_KEY_BASE` live in Fly secrets; retain that key across deployments.
Production has its own database; local development tasks are not copied.
Scheduled volume snapshots are enabled with five-day retention. Snapshot restore
has not yet been tested, and snapshots do not replace an independent backup.

Container builds may require authenticated Docker Hub access if its anonymous
pull-rate limit is reached.
