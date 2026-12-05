# ADR-0006: Lectures from YouTube: catalog in CI, playback via the official player

Status: Accepted · 2026-12

## Context
Future scope includes lectures hosted on YouTube. The repo is public, the app is offline-first, and YouTube's terms forbid downloading videos.

## Decision
- A curated list of approved channels/playlists lives in `content/lectures/*.json` (reviewed like any content).
- A scheduled CI job calls the YouTube Data API v3 with a key stored in **GitHub Actions secrets** and writes metadata (title, speaker, duration, video id) into a lectures pack.
- The app never contains an API key. Playback uses the official embedded player and requires internet; offline the app shows metadata and "يحتاج اتصالًا".
- No video files are downloaded or cached.

## Consequences
+ No secret in the client; respects YouTube terms; works offline for browsing.
− Watching needs a connection (stated clearly in UI). Kids' screens do not show lectures in phase 1.
