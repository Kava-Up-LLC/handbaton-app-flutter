// Test helper: a ctx like AppAmbit's, backed by a real in-memory SQLite with HandbatonDb's schema.
// Rows come back positional with their column names, the way Cloud Code hands them over. Pushes are
// recorded instead of sent; the relay is a fake `fetch` that runs the other app's `notify` (see the test).
import { DatabaseSync } from 'node:sqlite';
import { readFileSync } from 'node:fs';

const here = new URL('.', import.meta.url);
export const SCHEMA = readFileSync(new URL('schema.sql', here), 'utf8');

export const newDb = () => {
  const db = new DatabaseSync(':memory:');
  db.exec(SCHEMA);
  return db;
};

// Like AppAmbit's database: rows_written also counts index entries. Measured on HandbatonDb (2026-11-27): a one-row
// UPDATE of an indexed column reports 2, a one-row INSERT into a table with an index reports 3, no match reports 0.
// Here every written row counts 2, so code that expects exactly 1 fails like it would for real.
const exec = (db, sql, params = []) => {
  const st = db.prepare(sql);
  if (/^\s*(select|with)/i.test(sql) || /\breturning\b/i.test(sql)) {
    const before = db.prepare('SELECT total_changes() AS n').get().n;
    const out = st.all(...params);
    const changed = db.prepare('SELECT total_changes() AS n').get().n - before;
    const columns = out.length ? Object.keys(out[0]) : [];
    return { columns, rows: out.map((r) => columns.map((c) => r[c])), rows_read: out.length, rows_written: changed * 2 };
  }
  const info = st.run(...params);
  return { columns: [], rows: [], rows_read: 0, rows_written: Number(info.changes) * 2 };
};

// One AppAmbit app (ios or android): its env, its secrets, the pushes it sent.
export const fakeApp = ({ db, platform = 'ios', alertMinutes = 2, secret = 'relay-secret-test', pushFails = false, pushHangs = false } = {}) => {
  const pushes = [];
  const trips = { n: 0 }; // database round trips (db or batch calls)
  const ctxFor = (body = {}, consumer = null) => ({
    req: { body },
    consumer,
    env: { PLATFORM: platform, ALERT_MINUTES: String(alertMinutes), ...(pushHangs ? { PUSH_WAIT_MS: '50' } : {}) },
    secrets: { RELAY_SECRET: secret, OTHER_APP_KEY: `key-of-the-${platform === 'ios' ? 'android' : 'ios'}-app` },
    log: () => {},
    appambit: {
      // A real network hop: every query yields, so two calls in Promise.all interleave like two phones.
      db: async (sql, params = []) => {
        trips.n++;
        await new Promise((r) => setImmediate(r));
        return { results: [exec(db, sql, params)] };
      },
      // Like AppAmbit's batch(statements, transaction): one round trip, one result per statement.
      batch: async (statements) => {
        trips.n++;
        await new Promise((r) => setImmediate(r));
        return { results: statements.map((s) => exec(db, s.sql, s.params ?? [])) };
      },
      push: async (p) => {
        await new Promise((r) => setImmediate(r));
        if (pushHangs) return new Promise(() => {}); // the cold-start hang seen on 2026-11-27: never resolves
        if (pushFails) throw Object.assign(new Error('x'), { code: 'push_failed' });
        pushes.push(p);
        return { result: { queued: true } };
      },
    },
  });
  return { platform, pushes, trips, ctxFor };
};
