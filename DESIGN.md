---
name: Codex Dashboard
description: A private working proof room for supervising local Codex tasks.
colors:
  proof-paper: "#f4f3ed"
  proof-white: "#fffef8"
  carbon: "#171814"
  graphite: "#686a62"
  rule: "#c8c8bd"
  rule-dark: "#94968c"
  cobalt: "#2f5cff"
  cobalt-dark: "#2043bd"
  cobalt-wash: "#e7ebff"
  approval-orange: "#ed6a2c"
  approval-wash: "#fff0e8"
  error: "#9f2d1f"
  error-wash: "#ffe2dc"
  success: "#287350"
  rack-paper: "#e8e7df"
typography:
  display:
    fontFamily: "Inter, ui-sans-serif, system-ui, -apple-system, BlinkMacSystemFont, Segoe UI, sans-serif"
    fontSize: "clamp(2rem, 4vw, 4rem)"
    fontWeight: 820
    lineHeight: 0.98
    letterSpacing: "-0.04em"
  headline:
    fontFamily: "Inter, ui-sans-serif, system-ui, sans-serif"
    fontSize: "clamp(1.45rem, 3vw, 2.65rem)"
    fontWeight: 820
    lineHeight: 0.98
    letterSpacing: "-0.04em"
  title:
    fontFamily: "Inter, ui-sans-serif, system-ui, sans-serif"
    fontSize: "0.94rem"
    fontWeight: 780
    lineHeight: 1.5
    letterSpacing: "-0.01em"
  body:
    fontFamily: "Inter, ui-sans-serif, system-ui, sans-serif"
    fontSize: "0.92rem"
    fontWeight: 400
    lineHeight: 1.65
    letterSpacing: "normal"
  contentHeading:
    fontFamily: "Inter, ui-sans-serif, system-ui, sans-serif"
    fontSize: "1.15rem"
    fontWeight: 780
    lineHeight: 1.35
    letterSpacing: "-0.02em"
  label:
    fontFamily: "Inter, ui-sans-serif, system-ui, sans-serif"
    fontSize: "0.70rem"
    fontWeight: 810
    lineHeight: 1.5
    letterSpacing: "0.115em"
  control:
    fontFamily: "Inter, ui-sans-serif, system-ui, sans-serif"
    fontSize: "0.75rem"
    fontWeight: 780
    lineHeight: 1.1
    letterSpacing: "normal"
  machine:
    fontFamily: "ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, Liberation Mono, monospace"
    fontSize: "0.72rem"
    fontWeight: 400
    lineHeight: 1.55
    letterSpacing: "normal"
rounded:
  handled: "2px"
  status: "999px"
spacing:
  hairline: "1px"
  compact: "0.55rem"
  control: "0.75rem"
  ticket: "1rem"
  rack: "1.15rem"
components:
  button-primary:
    backgroundColor: "{colors.cobalt}"
    textColor: "{colors.proof-white}"
    rounded: "{rounded.handled}"
    padding: "0.55rem 0.85rem"
    height: "2.45rem"
    typography: "{typography.label}"
  button-secondary:
    backgroundColor: "{colors.proof-white}"
    textColor: "{colors.carbon}"
    rounded: "{rounded.handled}"
    padding: "0.55rem 0.85rem"
    height: "2.45rem"
    typography: "{typography.label}"
  button-approval:
    backgroundColor: "{colors.approval-orange}"
    textColor: "{colors.carbon}"
    rounded: "{rounded.handled}"
    padding: "0.55rem 0.85rem"
    height: "2.45rem"
    typography: "{typography.label}"
  input:
    backgroundColor: "{colors.proof-white}"
    textColor: "{colors.carbon}"
    rounded: "{rounded.handled}"
    padding: "0.65rem 0.72rem"
    width: "100%"
  status:
    backgroundColor: "{colors.cobalt-wash}"
    textColor: "{colors.cobalt-dark}"
    rounded: "{rounded.status}"
    padding: "0.12rem 0.42rem"
    height: "1.35rem"
    typography: "{typography.machine}"
---

# Design System: Codex Dashboard

## Overview

**Creative North Star: "The Working Proof Room"**

The interface uses the durable grammar of print-room job control: cool paper, carbon rules, clipped tickets, continuous proof strips, and unmistakable approval stamps. It feels like a place where work is checked and released, not a nostalgic imitation of a print shop. The browser is the owner's supervisory desk; the live Codex process remains the subject.

The system is compact and information-rich without becoming anxious. Work state is always visible in plain language. One authored motion carries the metaphor: new execution events feed into the active proof strip, while approval slips settle into their final state.

**Key Characteristics:**

- Paper-light surfaces with ink-dark structure.
- Cobalt grease-pencil marks identify navigation and interaction.
- Safety orange is reserved for decisions awaiting the owner.
- Long vertical proof strips hold chronological work without a dashboard-card wall.
- Monospace appears only for machine-authored content.

## Colors

Cool neutrals own the scene, cobalt identifies interaction, and orange appears only when a consequential decision needs attention. The frontmatter is the normative palette.

### Primary

- **Grease-pencil cobalt:** primary actions, active navigation, live-event markers, links, and focus rings.

### Secondary

- **Approval orange:** unresolved owner decisions only; pair it with carbon text, never white text.

### Neutral

- **Proof paper:** the persistent canvas.
- **Proof white:** handled fields, slips, and the composer tray.
- **Carbon ink:** primary text, the masthead, and structural marks.
- **Graphite:** secondary copy and completed metadata.
- **Rule gray:** dividers and inactive ticket edges.

**The Pending Ink Rule.** Approval orange never decorates ordinary navigation or completed work; its presence always means the owner must decide something.

## Typography

**Display Font:** Inter/system UI sans-serif

**Body Font:** Inter/system UI sans-serif

**Label/Mono Font:** platform monospace

**Character:** utilitarian, sharply edited, and comfortable across long sessions. Hierarchy comes from weight, measure, and spacing instead of novelty typefaces.

### Hierarchy

- **Display** (820, fluid 2–4rem, 0.98): empty-state and form-sheet instructions only.
- **Headline** (820, fluid 1.45–2.65rem, 0.98): the current task title.
- **Title** (780, 0.94rem, 1.5): workspace and event titles.
- **Body** (400, 0.92rem, 1.65): instructions and agent output, capped near 70 characters.
- **Content heading** (780, 1.15rem, 1.35): headings within rendered task output.
- **Label** (810, 0.70rem, 0.115em): fixed production annotations, usually uppercase.
- **Control** (780, 0.75rem, 1.1): compact button and task-ticket copy.
- **Machine** (400, 0.72rem, 1.55): commands, paths, identifiers, timestamps, and raw output.

**The Machine Text Rule.** Human instructions remain in the body face; only genuinely machine-authored content uses monospace.

## Layout

The desktop shell uses a 16–19rem job rack beside one dominant proof surface. The event sequence is continuous rather than a grid of equal cards, with a single vertical rule tying events together. Repository path, start time, and selectable full thread ID form a compact job docket beneath the title. A fixed composer stays at the bottom of the active proof.

At 900px and below the rack becomes a full-width grid above the proof. At 640px the proof drops secondary masthead text, simplifies metadata, and stacks approval actions without hiding state or output. Spacing follows a compact 0.55–1.15rem control-and-ticket rhythm, expanding only around empty states and proof margins.

## Elevation & Depth

Depth is structural and rare. Paper tone and single rules separate most surfaces. Only a pending approval, login sheet, or lifted composer receives a shadow.

### Shadow Vocabulary

- **Handled slip** (`4px 5px 18px rgb(23 24 20 / 14%)`): unresolved approvals and the locked-room sign-in sheet.
- **Lifted tray** (`0 -5px 20px rgb(23 24 20 / 8%)`): the fixed follow-up composer.

**The Flat Until Handled Rule.** A surface gains shadow only when it is waiting to be handled or actively floats over the proof.

## Shapes

Forms are clipped and workmanlike. Frequently handled controls use a protective 2px radius; status tickets alone use a full pill silhouette. Containers stay square, with thin production rules and occasional heavier left borders indicating active or consequential state.

## Components

### Buttons

- **Shape:** compact handled corners (2px), minimum height 2.45rem.
- **Primary:** cobalt field with proof-white text and a darker production edge.
- **Approval:** orange field with carbon text for accessible contrast and an orange production edge.
- **Hover / Focus:** one-pixel lift on hover; a three-pixel cobalt outline on keyboard focus; no motion under reduced-motion preference.
- **Secondary:** proof-white field with a rule-gray edge.

### Status Tickets

- **Style:** compact monospace pills with both a text label and a state-specific tone.
- **State:** cobalt wash means running, orange wash means approval pending, neutral gray means idle, and muted red means failed.

### Inputs / Fields

- **Style:** proof-white fill, one-pixel dark rule, 2px handled corners, and full-width layout.
- **Focus:** global three-pixel cobalt focus outline with offset.
- **Error / Disabled:** errors use a red left rule and plain-language message; disabled actions remain legible and show a wait cursor.

### Navigation

- **Style:** workspace tickets and chronological task rows inside a structural rack. The active task uses proof white and a four-pixel cobalt left rule.
- **Mobile:** workspaces form a responsive top grid before the proof rather than becoming an off-canvas drawer.

### Continuous Proof

Events sit on one vertical production rule, with a semantic production mark for user, Codex, plan, command, file, or tool work. Stored items carry sequence numbers and live events carry truthful received times. Human and agent prose stays open on the paper; commands use compact command/result rows with expandable carbon output, while files show operation, path, diff counts, and an expandable patch. Live additions enter with a short vertical feed motion and cross-blur, disabled by reduced-motion preference.

### Approval Slip

A pending decision is the only warm, shadowed component. It combines an explicit "Approval required" stamp, reason or command, server path, and paired accept/decline controls. Color is supplementary; the copy is sufficient on its own.

## Do's and Don'ts

### Do:

- **Do** keep the current task and live state legible in the first viewport.
- **Do** let chronological work form one readable proof strip.
- **Do** make approvals understandable without relying on color.
- **Do** preserve visible keyboard focus on every control.

### Don't:

- **Don't** turn ordinary events into a wall of same-sized cards.
- **Don't** use orange for generic energy, branding, or hover decoration.
- **Don't** disguise raw commands or diffs as friendly prose.
- **Don't** add print-room artifacts without a functional meaning.
