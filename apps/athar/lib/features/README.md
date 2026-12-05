# Features

One folder per feature. Each follows the same three layers — the dependency arrow points INWARD only:

```
features/<feature>/
  domain/        pure Dart: entities specific to the feature, use cases (only when there is real logic)
  data/          adapters: talks to ContentRepository / UserDatabase, maps to domain
  presentation/  widgets + Riverpod providers/notifiers. Never imports data/ directly, never SQL, never JSON.
```

Planned features (docs/TASKS.md): `onboarding`, `adult_home`, `event`, `source_sheet`, `timeline`, `map`, `people`, `poems`,
`search`, `kids_home`, `kids_journey`, `kids_story`, `games_order`, `games_walk`, `rewards`, `parents`, `settings`, `downloads`.
Shared cross-feature code goes to a package, not to another feature.
