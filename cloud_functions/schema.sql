-- HandbatonDb (spec §5). Run once in the HandbatonDb SQL editor. Linked to both AppAmbit apps
-- (Handbaton - App - iOS, Handbaton - App - Android), so an iPhone and an Android see the same business.
-- Timestamps come from the database clock, never the phone.

CREATE TABLE IF NOT EXISTS businesses (
  id          TEXT PRIMARY KEY,
  code        TEXT NOT NULL UNIQUE,
  name        TEXT NOT NULL,
  created_by  TEXT NOT NULL,
  created_at  TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS members (
  business_id  TEXT NOT NULL REFERENCES businesses(id),
  device_id    TEXT NOT NULL,
  name         TEXT NOT NULL,
  role         TEXT NOT NULL,
  platform     TEXT NOT NULL,
  consumer_id  TEXT,
  joined_at    TEXT NOT NULL,
  PRIMARY KEY (business_id, device_id)
);

CREATE TABLE IF NOT EXISTS handoffs (
  id               TEXT PRIMARY KEY,
  business_id      TEXT NOT NULL REFERENCES businesses(id),
  from_shift       TEXT NOT NULL,
  to_shift         TEXT NOT NULL,
  note             TEXT NOT NULL,
  incident         INTEGER NOT NULL DEFAULT 0,
  author_device    TEXT NOT NULL,
  author_name      TEXT NOT NULL,
  created_at       TEXT NOT NULL,
  received_by      TEXT,
  received_by_name TEXT,
  received_at      TEXT,
  alert_sent_at    TEXT
);

CREATE TABLE IF NOT EXISTS pending_items (
  id              TEXT PRIMARY KEY,
  business_id     TEXT NOT NULL REFERENCES businesses(id),
  handoff_id      TEXT NOT NULL REFERENCES handoffs(id),
  text            TEXT NOT NULL,
  position        INTEGER NOT NULL,
  created_at      TEXT NOT NULL,
  closed_by_name  TEXT,
  closed_at       TEXT
);

CREATE INDEX IF NOT EXISTS idx_handoffs_business ON handoffs(business_id, created_at);
CREATE INDEX IF NOT EXISTS idx_items_open ON pending_items(business_id, closed_at);
