---
version: 1
slug: "app-views-workspaces-index-html-erb"
primary_target: "app/views/workspaces/index.html.erb"
related_targets: ["app/views/codex_threads/show.html.erb","app/views/sessions/new.html.erb"]
---

Scope: the authenticated workspace index, active thread view, approval states, and sign-in screen. Mode: Operate.

The owner needs to add an existing server repository, start a task, recognize whether it is running or waiting, inspect the chronological event stream, answer consequential approvals, send a follow-up, and interrupt a turn. Important content is repository path, task title, current state, human and agent messages, command/output, file changes, and pending decisions.

Direction: The Working Proof Room. The memorable moment is a live task feeding into one continuous proof strip while an approval arrives as a job slip that must be visibly accepted or declined. The UI must stay calm during ordinary work and reserve approval orange for owner decisions.

Constraints: server-rendered Rails/Hotwire, responsive browser UI, keyboard access, no fabricated metrics, no repository cloning in version one, and no exposure of the App Server transport.

Resolved: command and result share a compact proof row; long output and file diffs remain available in expandable carbon fields.
