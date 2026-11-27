// The block every Handbaton function carries. Cloud Code deploys one file per function, so this is
// copied verbatim into business.mjs, handoff.mjs, receive.mjs, items.mjs, check_overdue.mjs and notify.mjs
// by `make.mjs`. Edit it here and run `node cloud_functions/make.mjs` — never edit the copies by hand.
import { randomUUID } from 'node:crypto';

// db() answers { results: [{ columns, rows, ... }] } with positional rows. Turn them into objects.
const rows = (res) => {
  const r = res?.results?.[0];
  if (!r) return [];
  return (r.rows ?? []).map((row) =>
    Array.isArray(row) ? Object.fromEntries(r.columns.map((c, i) => [c, row[i]])) : row,
  );
};
// rows_written also counts index entries (a one-row UPDATE of an indexed column reports 2), so a conditional
// UPDATE by id "won" when it is > 0, never "=== 1".
const written = (res) => Number(res?.results?.[0]?.rows_written ?? 0);
const input = (ctx) => ctx.req?.body ?? ctx.req ?? ctx.event ?? {};
const q = async (ctx, sql, params = []) => rows(await ctx.appambit.db(sql, params));
const run = async (ctx, sql, params = []) => written(await ctx.appambit.db(sql, params));
// Several reads in ONE round trip ([[sql, params], ...] -> [rows, rows, ...]). AppAmbit hangs calls whose database
// work overlaps another call's (cloud_functions/README.md), so a call should spend as little time there as it can.
const qMany = async (ctx, statements) => {
  const res = await ctx.appambit.batch(statements.map(([sql, params]) => ({ sql, params })), false);
  return (res?.results ?? []).map((r) => rows({ results: [r] }));
};
// The database clock, never the phone. Milliseconds keep two handoffs in the same second in order.
const NOW = "strftime('%Y-%m-%d %H:%M:%f','now')";
const iso = (t) => (t ? `${String(t).replace(' ', 'T')}Z` : null);
const fail = (error, extra = {}) => ({ ok: false, error, ...extra });
const log = (ctx, ...a) => ctx.log?.(...a);

const validId = (v) => typeof v === 'string' && /^[A-Za-z0-9-]{8,64}$/.test(v);
// A trimmed string of min..max characters (inner runs of spaces kept), or null when the value isn't one.
const text = (v, min, max) => {
  if (typeof v !== 'string') return null;
  const t = v.trim();
  return t.length >= min && t.length <= max ? t : null;
};
const oneLine = (v, min, max) => text(typeof v === 'string' ? v.replace(/\s+/g, ' ') : v, min, max);

// Business codes (spec §2 rule 2): no 0/O/1/I/L. Joining ignores case and spaces.
const CODE_CHARS = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
const CODE_LENGTH = 6;
const cleanCode = (v) => (typeof v === 'string' ? v.toUpperCase().replace(/[^A-Z0-9]/g, '') : '');

const SHIFTS = ['morning', 'afternoon', 'night'];
const SHIFT_LABEL = { morning: 'Morning', afternoon: 'Afternoon', night: 'Night' };
const ROLES = ['staff', 'manager'];
const PLATFORMS = ['ios', 'android'];

// 30 normally, 2 for the test and the video (spec §2 rule 7). A Cloud Code env var.
const alertMinutes = (ctx) => {
  const n = Number(ctx.env?.ALERT_MINUTES ?? ctx.secrets?.ALERT_MINUTES ?? 30);
  return Number.isFinite(n) && n > 0 ? n : 30;
};
const thisPlatform = (ctx) => {
  const p = String(ctx.env?.PLATFORM ?? ctx.secrets?.PLATFORM ?? '').toLowerCase();
  return PLATFORMS.includes(p) ? p : null;
};

const memberOf = async (ctx, businessId, deviceId) => {
  if (!validId(businessId) || !validId(deviceId)) return null;
  const [m] = await q(ctx,
    'SELECT business_id, device_id, name, role, platform FROM members WHERE business_id = ? AND device_id = ?',
    [businessId, deviceId]);
  return m ?? null;
};

// ---- handoffs as the phone sees them

// Whole seconds between two database times. Integer math on purpose: julianday() is a float, and
// "3 minutes" came out as 2.9999… → 2 (reproduced in the tests, 9 runs out of 15).
const secondsSince = (col, until = "'now'") => `(CAST(strftime('%s', ${until}) AS INTEGER) - CAST(strftime('%s', ${col}) AS INTEGER))`;
const isLate = (col) => `${secondsSince(col)} >= ? * 60`;

// Status from the database clock (spec §2 rule 7). One `?` = ALERT_MINUTES.
const HANDOFF_COLUMNS = `h.id, h.business_id, h.from_shift, h.to_shift, h.note, h.incident, h.author_device,
  h.author_name, h.created_at, h.received_by, h.received_by_name, h.received_at,
  CASE WHEN h.received_at IS NOT NULL THEN 'received'
       WHEN ${isLate('h.created_at')} THEN 'not_received'
       ELSE 'waiting' END AS status,
  ${secondsSince('h.created_at', "COALESCE(h.received_at, 'now')")} / 60 AS minutes_waiting,
  (SELECT COUNT(*) FROM pending_items p WHERE p.handoff_id = h.id AND p.closed_at IS NULL) AS items_open`;

const handoffJson = (h, deviceId) => ({
  id: h.id,
  from_shift: h.from_shift,
  to_shift: h.to_shift,
  note: h.note,
  incident: Number(h.incident) === 1,
  author_name: h.author_name,
  by_me: h.author_device === deviceId,
  created_at: iso(h.created_at),
  status: h.status,
  minutes_waiting: Math.max(0, Number(h.minutes_waiting ?? 0)),
  received_by_name: h.received_by_name ?? null,
  // "Received by you" on the card (design/screens/07) — never the other phone's id.
  received_by_me: h.received_by != null && h.received_by === deviceId,
  received_at: iso(h.received_at),
  items_open: Number(h.items_open ?? 0),
});

const readHandoff = async (ctx, businessId, handoffId) => {
  const [h] = await q(ctx, `SELECT ${HANDOFF_COLUMNS} FROM handoffs h WHERE h.id = ? AND h.business_id = ?`,
    [alertMinutes(ctx), handoffId, businessId]);
  return h ?? null;
};

// "Carried" (spec §2 rule 9): how many handoffs were written in the business after the item's own.
const ITEM_COLUMNS = `p.id, p.text, p.handoff_id, p.position, p.closed_by_name, p.closed_at,
  h.from_shift, h.to_shift, h.author_name, h.created_at AS handoff_at,
  (SELECT COUNT(*) FROM handoffs h2 WHERE h2.business_id = h.business_id AND h2.created_at > h.created_at) AS carried`;

const itemJson = (i) => ({
  id: i.id,
  text: i.text,
  handoff_id: i.handoff_id,
  from_shift: i.from_shift,
  to_shift: i.to_shift,
  author_name: i.author_name,
  carried: Number(i.carried ?? 0),
  closed_by_name: i.closed_by_name ?? null,
  closed_at: iso(i.closed_at),
});

// ---- push (spec §4.1): this app pushes its own platform, the other app's `notify` pushes the rest

const API = 'https://appambit.com/api';
const RELAY_DEVICE = 'handbaton-relay';

const baton = (h) => `${SHIFT_LABEL[h.from_shift]} → ${SHIFT_LABEL[h.to_shift]}`;
const possessive = (name) => (/s$/i.test(name) ? `${name}'` : `${name}'s`);

const pushMessage = (kind, h, minutes) => kind === 'overdue'
  ? {
    title: 'Handbaton · Manager',
    body: `${baton(h)} was not received. Nobody confirmed ${possessive(h.author_name)} handoff in ${minutes} min.`,
  }
  : {
    title: 'Handbaton',
    body: `New handoff from ${h.author_name}: ${baton(h)}${Number(h.incident) === 1 ? ' · Incident' : ''}`,
  };

// new_handoff → every member but the author. overdue → every manager but the author.
const recipients = async (ctx, kind, h, platform) => {
  const params = [h.business_id, h.author_device];
  let sql = `SELECT consumer_id, platform FROM members
             WHERE business_id = ? AND device_id <> ? AND consumer_id IS NOT NULL AND consumer_id <> ''`;
  if (kind === 'overdue') sql += " AND role = 'manager'";
  if (platform) {
    sql += ' AND platform = ?';
    params.push(platform);
  }
  return q(ctx, sql, params);
};

// How long one push may take before it counts as failed. A push is usually queued in < 1 s, but the first
// one after a cold start once never answered (2026-11-27) and the phone gave up at 40 s with the handoff
// already saved. The relay gets a little longer, since the other app's notify waits for its own pushes.
const pushWait = (ctx) => Number(ctx.env?.PUSH_WAIT_MS) || 10000;
const within = (ms, promise) => {
  let timer;
  const late = new Promise((_resolve, reject) => {
    timer = setTimeout(() => reject(Object.assign(new Error('timed out'), { code: 'timeout' })), ms);
  });
  return Promise.race([promise, late]).finally(() => clearTimeout(timer));
};

// All the pushes run at the same time.
const pushEach = async (ctx, list, message, data) => {
  const sent = await Promise.all(list.map(async ({ consumer_id: consumerId }) => {
    try {
      const n = Number(consumerId);
      await within(pushWait(ctx),
        ctx.appambit.push({ ...message, data, consumer_id: Number.isFinite(n) ? n : consumerId }));
      return true;
    } catch (e) {
      log(ctx, 'push failed', String(e?.code ?? e?.message ?? e));
      return false;
    }
  }));
  const notified = sent.filter(Boolean).length;
  return { notified, failed: sent.length - notified };
};

const postJson = async (url, body, token, ms) => {
  const res = await fetch(url, {
    method: 'POST',
    signal: AbortSignal.timeout(ms),
    headers: {
      'Content-Type': 'application/json',
      Accept: 'application/json',
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
    },
    body: JSON.stringify(body),
  });
  if (!res.ok) throw Object.assign(new Error(`HTTP ${res.status}`), { code: `relay_http_${res.status}` });
  return res.json();
};

// Asks the other platform's AppAmbit app to push its members: a consumer token for that app (one fixed
// "relay" consumer), then its `notify` function with RELAY_SECRET. Copied from Grocelet's start_shopping.
const relay = async (ctx, kind, h) => {
  const appKey = ctx.secrets?.OTHER_APP_KEY ?? ctx.env?.OTHER_APP_KEY;
  const secret = ctx.secrets?.RELAY_SECRET ?? ctx.env?.RELAY_SECRET;
  if (!appKey || !secret) throw Object.assign(new Error('relay not configured'), { code: 'relay_not_configured' });
  const consumer = await postJson(`${API}/consumer`, {
    app_key: appKey, app_version: '1.0.0', device_id: RELAY_DEVICE, user_id: RELAY_DEVICE,
    device_model: 'Cloud Code relay', os: 'relay', country: 'US', language: 'en',
  }, null, pushWait(ctx));
  const res = await postJson(`${API}/fn/notify`,
    { business_id: h.business_id, kind, handoff_id: h.id, relay_secret: secret }, consumer.token,
    Math.round(pushWait(ctx) * 1.2));
  if (res?.ok !== true) throw Object.assign(new Error('relay refused'), { code: String(res?.error ?? 'relay_refused') });
  return { notified: Number(res.notified ?? 0), failed: Number(res.failed ?? 0) };
};

// The whole push for one handoff: this platform directly, the other one through the relay, in parallel.
const fanOut = async (ctx, kind, h) => {
  const message = pushMessage(kind, h, alertMinutes(ctx));
  const data = { open: 'handoff', id: String(h.id), kind };
  const mine = thisPlatform(ctx);
  const all = await recipients(ctx, kind, h, null);
  if (!mine) {
    log(ctx, 'PLATFORM not set: pushing every recipient from this app');
    return pushEach(ctx, all, message, data);
  }
  const here = all.filter((r) => r.platform === mine);
  const away = all.filter((r) => r.platform !== mine);
  const results = await Promise.all([
    pushEach(ctx, here, message, data),
    away.length === 0 ? { notified: 0, failed: 0 } : relay(ctx, kind, h).catch((e) => {
      log(ctx, 'relay failed', String(e?.code ?? e?.message ?? e));
      return { notified: 0, failed: away.length };
    }),
  ]);
  return {
    notified: results.reduce((n, r) => n + r.notified, 0),
    failed: results.reduce((n, r) => n + r.failed, 0),
  };
};

// ---- the overdue check (spec §4.2), shared by check_overdue and every `handoff` list call

// For each handoff past ALERT_MINUTES with no Received and no alert yet: claim it with ONE conditional
// UPDATE (so two checks at once never alert twice), then push every manager. Answers how many it alerted.
const overdueQuery = (ctx, businessId = null) => {
  const params = [alertMinutes(ctx)];
  let sql = `SELECT id, business_id FROM handoffs
             WHERE received_at IS NULL AND alert_sent_at IS NULL
               AND ${isLate('created_at')}`;
  if (businessId) {
    sql += ' AND business_id = ?';
    params.push(businessId);
  }
  return [sql, params];
};

const checkOverdue = async (ctx, businessId = null) => alertDue(ctx, await q(ctx, ...overdueQuery(ctx, businessId)));

// Claims and alerts the handoffs [checkOverdue] found due. Answers how many it alerted.
const alertDue = async (ctx, due) => {
  let alerted = 0;
  for (const { id, business_id: bid } of due) {
    const claimed = await run(ctx,
      `UPDATE handoffs SET alert_sent_at = ${NOW} WHERE id = ? AND alert_sent_at IS NULL AND received_at IS NULL`,
      [id]);
    if (claimed === 0) continue; // another check (or a Received) got there first
    alerted++;
    const h = await readHandoff(ctx, bid, id);
    if (h) await fanOut(ctx, 'overdue', h);
  }
  return alerted;
};
