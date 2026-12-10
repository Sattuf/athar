-- Athar CONTENT pack schema (read-only on device). schema_version = 2
-- One SQLite file per pack (e.g. hijra-1.0.0.db). Replaced whole on update; NEVER holds user data.
-- IDs are global, stable strings and are never reused or renamed (see docs/DATA_MODEL.md §ID policy).
PRAGMA foreign_keys = ON;

CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);           -- pack_id, pack_version, schema_version, built_at, include_drafts

CREATE TABLE sources (id TEXT PRIMARY KEY, title TEXT NOT NULL, edition TEXT, editors TEXT, external_url TEXT);

CREATE TABLE events (
  id TEXT PRIMARY KEY, title TEXT NOT NULL, summary TEXT NOT NULL,
  date_hijri TEXT, date_gregorian TEXT, date_refers_to TEXT,
  sort_key INTEGER NOT NULL DEFAULT 0, status TEXT NOT NULL CHECK (status IN ('draft','in_review','approved','rejected'))
);
CREATE TABLE sections (id TEXT PRIMARY KEY, event_id TEXT NOT NULL REFERENCES events(id), title TEXT NOT NULL, ord INTEGER NOT NULL);

CREATE TABLE items (                         -- one narrated report (خبر)
  id TEXT PRIMARY KEY,                       -- global: '<event>.<local>' e.g. 'hijra.2.3'
  event_id TEXT NOT NULL REFERENCES events(id),
  section_id TEXT NOT NULL REFERENCES sections(id),
  ord INTEGER NOT NULL,
  text TEXT NOT NULL,                        -- our wording (adult level)
  quote TEXT NOT NULL,                       -- verbatim lafz from the source
  layer TEXT NOT NULL CHECK (layer IN ('ishaq','hisham','poetry','aqwal')),
  kids_allowed INTEGER NOT NULL DEFAULT 1,
  status TEXT NOT NULL CHECK (status IN ('draft','in_review','approved','rejected'))
);
CREATE INDEX items_event ON items(event_id, ord);

CREATE TABLE refs (                          -- citation; many per item
  id INTEGER PRIMARY KEY,
  owner_id TEXT NOT NULL,                    -- item / event / poem id
  source_id TEXT NOT NULL REFERENCES sources(id),
  vol INTEGER NOT NULL, page INTEGER NOT NULL, url TEXT
);
CREATE INDEX refs_owner ON refs(owner_id);

CREATE TABLE people (id TEXT PRIMARY KEY, name TEXT NOT NULL, honorific TEXT, role_note TEXT);
-- A person's lineage (nasab) or, when the book gives none, how it identifies them: a verbatim quote with its page.
CREATE TABLE person_lineage (person_id TEXT PRIMARY KEY REFERENCES people(id), kind TEXT NOT NULL CHECK (kind IN ('nasab','identity')),
  quote TEXT NOT NULL, layer TEXT NOT NULL, source_id TEXT NOT NULL, vol INTEGER NOT NULL, page INTEGER NOT NULL, note TEXT);
CREATE TABLE places (id TEXT PRIMARY KEY, name TEXT NOT NULL, lat REAL, lng REAL, coords_status TEXT NOT NULL DEFAULT 'to_research');
CREATE TABLE item_people (item_id TEXT NOT NULL REFERENCES items(id), person_id TEXT NOT NULL REFERENCES people(id), PRIMARY KEY (item_id, person_id));
CREATE TABLE item_places (item_id TEXT NOT NULL REFERENCES items(id), place_id TEXT NOT NULL REFERENCES places(id), PRIMARY KEY (item_id, place_id));

CREATE TABLE route_stations (event_id TEXT NOT NULL REFERENCES events(id), ord INTEGER NOT NULL, names TEXT NOT NULL, -- JSON array: first = primary, rest = variants (فيه أقوال)
  lat REAL, lng REAL, coords_status TEXT NOT NULL DEFAULT 'to_research', PRIMARY KEY (event_id, ord));

CREATE TABLE scenes (id TEXT PRIMARY KEY, event_id TEXT NOT NULL REFERENCES events(id), ord INTEGER NOT NULL, title TEXT NOT NULL, draw_note TEXT, image_asset TEXT, audio_asset TEXT,
  art TEXT); -- v2: the place the scene's picture shows (ART_KINDS in tools/validate_content.py); image_asset = its fixed path
CREATE TABLE scene_texts (scene_id TEXT NOT NULL REFERENCES scenes(id), level TEXT NOT NULL CHECK (level IN ('young','kids','teen')), text TEXT NOT NULL, PRIMARY KEY (scene_id, level));
CREATE TABLE scene_items (scene_id TEXT NOT NULL REFERENCES scenes(id), item_id TEXT NOT NULL REFERENCES items(id), PRIMARY KEY (scene_id, item_id));

CREATE TABLE poems (id TEXT PRIMARY KEY, event_id TEXT REFERENCES events(id), title TEXT NOT NULL, audience TEXT NOT NULL DEFAULT 'adult', note TEXT, status TEXT NOT NULL);
CREATE TABLE verses (poem_id TEXT NOT NULL REFERENCES poems(id), ord INTEGER NOT NULL, sadr TEXT NOT NULL, ajuz TEXT NOT NULL, aqwal INTEGER NOT NULL DEFAULT 0, sharh TEXT, PRIMARY KEY (poem_id, ord));

-- v2: lessons (adults: our wording drawn from items; kids: the story's moral) and the kids' quiz. Each cites its items.
CREATE TABLE lessons (id TEXT PRIMARY KEY, event_id TEXT NOT NULL REFERENCES events(id), audience TEXT NOT NULL CHECK (audience IN ('adult','kids')),
  ord INTEGER NOT NULL, text TEXT NOT NULL, status TEXT NOT NULL);
CREATE TABLE lesson_items (lesson_id TEXT NOT NULL REFERENCES lessons(id), item_id TEXT NOT NULL REFERENCES items(id), PRIMARY KEY (lesson_id, item_id));
CREATE TABLE quiz (id TEXT PRIMARY KEY, event_id TEXT NOT NULL REFERENCES events(id), ord INTEGER NOT NULL, question TEXT NOT NULL,
  choices TEXT NOT NULL, answer INTEGER NOT NULL, status TEXT NOT NULL); -- choices: JSON array; answer: 0-based index
CREATE TABLE quiz_items (quiz_id TEXT NOT NULL REFERENCES quiz(id), item_id TEXT NOT NULL REFERENCES items(id), PRIMARY KEY (quiz_id, item_id));

-- Future packs (lectures, burda, other events) add rows, not tables, wherever possible. New tables = schema_version bump.
-- Videos found by tools/youtube_search.py and kept after review; streamed in YouTube's embedded player, never downloaded.
CREATE TABLE lectures (id TEXT PRIMARY KEY, event_id TEXT REFERENCES events(id), title TEXT NOT NULL, speaker TEXT NOT NULL,
  provider TEXT NOT NULL CHECK (provider IN ('youtube')), provider_id TEXT NOT NULL, duration_s INTEGER, start_s INTEGER, status TEXT NOT NULL,
  audience TEXT NOT NULL DEFAULT 'adult' CHECK (audience IN ('adult','kids')), thumbnail_url TEXT, views INTEGER); -- v2: audience, thumbnail, views
-- v2: further reading outside the book (tools/fetch_external.py), shown to adults only and marked as not from the book.
CREATE TABLE links (id TEXT PRIMARY KEY, event_id TEXT NOT NULL REFERENCES events(id), kind TEXT NOT NULL CHECK (kind IN ('article','map','timeline','book')),
  title TEXT NOT NULL, publisher TEXT NOT NULL, url TEXT NOT NULL, summary TEXT, licence TEXT, fetched_at TEXT, status TEXT NOT NULL);

-- Search: contentless FTS5 over NORMALIZED text (tools/arabic_normalize.py == athar_core normalize()).
CREATE VIRTUAL TABLE search USING fts5(norm, kind UNINDEXED, target_id UNINDEXED, tokenize = 'trigram');
-- trigram = substring match, so 'غار' finds 'الغار' and 'غارا' and 'بغار' without a stemmer.
-- Query rule (search_query() in both implementations): normalize, drop a leading 'ال' from tokens longer than 4 letters,
-- AND all tokens; tokens shorter than 3 letters fall back to LIKE on norm.
