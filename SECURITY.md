# Security & privacy

- Report vulnerabilities privately via GitHub Security Advisories, not public issues.
- The app collects no personal data and has no accounts. Children's data (profile names, progress) never leaves the device.
- No API keys in the repository or in app builds. CI secrets: `YOUTUBE_API_KEY`, store signing keys.
- Downloaded content packs are verified (size + sha256) before use.
