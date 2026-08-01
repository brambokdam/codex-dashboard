# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

## Users

The sole user is the owner of a private Arch Linux server. They access the dashboard from a browser to run and supervise Codex against repositories stored on that server.

## Product Purpose

Codex Dashboard provides a private, self-hosted graphical interface for local Codex tasks. Success means the owner can select a repository, start or continue a task, follow streamed work, review proposed actions, and answer approvals without maintaining an SSH terminal session.

## Positioning

The dashboard controls the official local `codex app-server` process directly. Code execution and repository state remain on the owner's server while the browser acts as a focused supervisory client.

## Operating Context

The application runs beside Codex CLI on a trusted Arch Linux server. Version one operates on repositories already present on that server. The owner adds those directories to an explicit workspace allowlist before Codex can use them.

## Capabilities and Constraints

- Private, single-user deployment.
- Ruby on Rails 8 with server-rendered views, Hotwire, Stimulus, and Action Cable; no React application.
- Start and resume local Codex threads, stream events, show command and file activity, interrupt active turns, and answer command or file-change approvals.
- Codex runs with workspace-scoped write access and user-routed approvals.
- The App Server connection remains local to the Rails process over standard input/output rather than being exposed to the network.
- Repository cloning and multi-user isolation are outside version one.

## Brand Commitments

The working product name is Codex Dashboard. Copy should be direct, calm, and operational rather than promotional.

## Evidence on Hand

There are no customer claims, benchmarks, logos, or external brand assets to present. Future work must not invent them.

## Product Principles

- Keep execution private and local to the owner's server.
- Make consequential actions legible before they are approved.
- Preserve the continuity of long-running Codex tasks.
- Prefer clear operational state over decorative dashboard metrics.
- Keep deployment and recovery simple enough for one owner to maintain.

## Accessibility & Inclusion

Primary workflows should be keyboard accessible, retain visible focus states, and expose status through text as well as color.
