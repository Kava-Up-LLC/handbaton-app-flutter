// node --test cloud_functions/*.test.mjs
// Against a real in-memory SQLite with HandbatonDb's schema and two fake AppAmbit apps (iOS + Android)
// that share it, like the real ones. The relay is a fake `fetch` that runs the other app's `notify`.
import { test, beforeEach, afterEach } from 'node:test';
import assert from 'node:assert/strict';
import { fakeApp, newDb } from './fake_ctx.mjs';
import * as business from './business.mjs';
import * as handoff from './handoff.mjs';
import * as receive from './receive.mjs';
import * as items from './items.mjs';
import * as checkOverdue from './check_overdue.mjs';
import * as notify from './notify.mjs';

const ANA = 'device-ana-00000001'; // iOS, staff
const MARTA = 'device-marta-0000002'; // Android, manager
const LUIS = 'device-luis-00000003'; // Android, staff
const PAULA = 'device-paula-0000004'; // iOS, manager
const STRANGER = 'device-xxx-00000009';
const CONSUMER = { [ANA]: 101, [MARTA]: 202, [LUIS]: 303, [PAULA]: 404 };
const PLATFORM = { [ANA]: 'ios', [MARTA]: 'android', [LUIS]: 'android', [PAULA]: 'ios', [STRANGER]: 'ios' };

let db, ios, android, apps, realFetch, relayCalls;

beforeEach(() => {
  db = newDb();
  ios = fakeApp({ db, platform: 'ios' });
  android = fakeApp({ db, platform: 'android' });
  apps = { ios, android };
  relayCalls = [];
  realFetch = globalThis.fetch;
  // The other app, as seen from Cloud Code: POST /api/consumer gives a token, POST /api/fn/notify runs notify there.
  const tokens = {};
  globalThis.fetch = async (url, init) => {
    const body = JSON.parse(init.body);
    const json = (v) => ({ ok: true, status: 200, json: async () => v });
    if (url.endsWith('/api/consumer')) {
      const app = body.app_key === 'key-of-the-android-app' ? android : ios;
      const token = `token-${app.platform}`;
      tokens[token] = app;
      return json({ token });
    }
    if (url.endsWith('/api/fn/notify')) {
      const app = tokens[init.headers.Authorization.replace('Bearer ', '')];
      relayCalls.push({ to: app.platform, kind: body.kind });
      return json(await notify.handler(app.ctxFor(body)));
    }
    throw new Error(`unexpected fetch ${url}`);
  };
});
afterEach(() => {
  globalThis.fetch = realFetch;
});

// Each phone calls through the AppAmbit app of its own platform, as itself.
const call = (fn, device, body) =>
  fn.handler(apps[PLATFORM[device]].ctxFor({ device_id: device, platform: PLATFORM[device], ...body },
    CONSUMER[device] ? { id: CONSUMER[device] } : null));

// Marta creates "Corner Café"; Ana, Luis and Paula join with the code.
const setup = async () => {
  const c = await call(business, MARTA, { action: 'create', name: 'Corner Café', my_name: 'Marta' });
  assert.equal(c.ok, true);
  for (const [d, n, role] of [[ANA, 'Ana', 'staff'], [LUIS, 'Luis', 'staff'], [PAULA, 'Paula', 'manager']]) {
    const j = await call(business, d, { action: 'join', code: c.code, my_name: n, role });
    assert.equal(j.ok, true);
  }
  return { bid: c.business_id, code: c.code };
};
const write = (device, bid, extra = {}) => call(handoff, device, {
  action: 'create', business_id: bid, from_shift: 'night', to_shift: 'morning',
  note: 'Freezer 2 alarm went off at 3:10. Reset it.', incident: false, items: [], ...extra,
});
const age = (handoffId, minutes) =>
  db.prepare(`UPDATE handoffs SET created_at = strftime('%Y-%m-%d %H:%M:%f','now', ?) WHERE id = ?`)
    .run(`-${minutes} minutes`, handoffId);
const pushesTo = (app, title) => app.pushes.filter((p) => !title || p.title === title).map((p) => p.consumer_id).sort();

test('code: 6 characters, never 0/O/1/I/L, unique', async () => {
  for (let i = 0; i < 2000; i++) assert.match(business.newCode(), /^[ABCDEFGHJKMNPQRSTUVWXYZ2-9]{6}$/);
  const codes = new Set();
  for (let i = 0; i < 30; i++) {
    const c = await call(business, MARTA, { action: 'create', name: `Café ${i}`, my_name: 'Marta' });
    assert.equal(c.ok, true);
    codes.add(c.code);
  }
  assert.equal(codes.size, 30);
});

test('create: the creator is a member (Manager by default); empty names are refused', async () => {
  const c = await call(business, MARTA, { action: 'create', name: '  Corner   Café ', my_name: 'Marta' });
  const g = await call(business, MARTA, { action: 'get', business_id: c.business_id });
  assert.equal(g.ok, true);
  assert.deepEqual(g.business, { id: c.business_id, name: 'Corner Café', code: c.code });
  assert.deepEqual(g.me, { name: 'Marta', role: 'manager' });
  assert.deepEqual(g.members, [{ name: 'Marta', role: 'manager' }]);
  for (const bad of [{ name: '' }, { my_name: ' ' }, { name: 'x'.repeat(41) }, { my_name: 'x'.repeat(21) },
    { role: 'owner' }]) {
    const r = await call(business, MARTA, { action: 'create', name: 'Corner Café', my_name: 'Marta', ...bad });
    assert.equal(r.error, 'BAD_INPUT', JSON.stringify(bad));
  }
});

test('peek and join by code ignore case and spaces; joining again updates, never duplicates', async () => {
  const { bid, code } = await setup();
  const messy = `${code.slice(0, 3).toLowerCase()} ${code.slice(3).toLowerCase()}`;
  const p = await call(business, STRANGER, { action: 'peek', code: messy });
  assert.deepEqual(p, { ok: true, name: 'Corner Café', created_by_name: 'Marta', members: 4 });
  assert.equal((await call(business, STRANGER, { action: 'peek', code: 'AAAAAA' })).error, 'NOT_FOUND');
  assert.equal((await call(business, STRANGER, { action: 'join', code: 'AAAAAA', my_name: 'X' })).error, 'NOT_FOUND');

  const again = await call(business, LUIS, { action: 'join', code: messy, my_name: 'Luis M', role: 'manager' });
  assert.deepEqual(again, { ok: true, business_id: bid });
  const g = await call(business, LUIS, { action: 'get', business_id: bid });
  assert.equal(g.members.length, 4);
  assert.deepEqual(g.me, { name: 'Luis M', role: 'manager' });
  // Joining defaults to Staff.
  await call(business, STRANGER, { action: 'join', code, my_name: 'Sam' });
  assert.equal((await call(business, STRANGER, { action: 'get', business_id: bid })).me.role, 'staff');
});

test('get saves the consumer id and platform for push', async () => {
  const { bid } = await setup();
  db.prepare('UPDATE members SET consumer_id = NULL WHERE device_id = ?').run(ANA);
  await call(business, ANA, { action: 'get', business_id: bid });
  const m = db.prepare('SELECT consumer_id, platform FROM members WHERE device_id = ?').get(ANA);
  assert.deepEqual({ ...m }, { consumer_id: '101', platform: 'ios' });
});

test('non-members are refused by every function', async () => {
  const { bid } = await setup();
  const h = await write(ANA, bid);
  const item = db.prepare('SELECT id FROM pending_items LIMIT 1').get();
  const checks = [
    [business, { action: 'get', business_id: bid }],
    [handoff, { action: 'list', business_id: bid }],
    [handoff, { action: 'get', business_id: bid, handoff_id: h.handoff.id }],
    [handoff, { action: 'create', business_id: bid, from_shift: 'night', to_shift: 'morning', note: 'x' }],
    [receive, { business_id: bid, handoff_id: h.handoff.id }],
    [items, { action: 'list', business_id: bid }],
    [items, { action: 'close', business_id: bid, item_id: item?.id ?? 'item-0000000001' }],
  ];
  for (const [fn, body] of checks) assert.equal((await call(fn, STRANGER, body)).error, 'NOT_MEMBER');
  assert.equal(db.prepare('SELECT COUNT(*) AS n FROM handoffs').get().n, 1);
});

test('handoff validation: note 1–500, From ≠ To, known shifts, up to 10 items of 1–80', async () => {
  const { bid } = await setup();
  const bad = [
    { note: '' }, { note: '   ' }, { note: 'x'.repeat(501) },
    { from_shift: 'night', to_shift: 'night' }, { from_shift: 'evening' },
    { items: Array.from({ length: 11 }, (_, i) => `Item ${i}`) }, { items: ['ok', ''] }, { items: ['x'.repeat(81)] },
    { items: 'not a list' },
  ];
  for (const b of bad) assert.equal((await write(ANA, bid, b)).error, 'BAD_INPUT', JSON.stringify(b).slice(0, 60));
  assert.equal(db.prepare('SELECT COUNT(*) AS n FROM handoffs').get().n, 0);
  const ok = await write(ANA, bid, { note: 'x'.repeat(500), items: Array.from({ length: 10 }, (_, i) => `Item ${i}`) });
  assert.equal(ok.ok, true);
  assert.equal(ok.handoff.items_open, 10);
});

test('new handoff: everyone else gets the push on iPhone AND Android (relay); the author does not', async () => {
  const { bid } = await setup();
  const h = await write(ANA, bid, { incident: true, items: ['Call the freezer tech back', 'Milk delivery: check the count'] });
  assert.equal(h.ok, true);
  assert.deepEqual({ notified: h.notified, failed: h.failed }, { notified: 3, failed: 0 });
  assert.equal(h.sent_to, 3); // Marta, Luis, Paula
  assert.equal(h.handoff.status, 'waiting');
  assert.equal(h.handoff.by_me, true);
  assert.equal(h.handoff.incident, true);
  assert.equal(h.handoff.author_name, 'Ana');
  assert.equal(h.handoff.items_open, 2);
  // iOS app pushes Paula directly; the Android app (through notify) pushes Marta and Luis. Never Ana (101).
  assert.deepEqual(pushesTo(ios), [404]);
  assert.deepEqual(pushesTo(android), [202, 303]);
  assert.deepEqual(relayCalls, [{ to: 'android', kind: 'new_handoff' }]);
  const p = android.pushes[0];
  assert.equal(p.title, 'Handbaton');
  assert.equal(p.body, 'New handoff from Ana: Night → Morning · Incident');
  assert.deepEqual(p.data, { open: 'handoff', id: h.handoff.id, kind: 'new_handoff' });

  // The other way: Luis (Android) writes, Ana and Paula get it through the iOS app.
  const h2 = await write(LUIS, bid, { from_shift: 'morning', to_shift: 'afternoon' });
  assert.equal(h2.notified, 3);
  assert.equal(ios.pushes.at(-1).body, 'New handoff from Luis: Morning → Afternoon');
});

test('a relay that fails still saves the handoff and reports the failed pushes', async () => {
  const { bid } = await setup();
  globalThis.fetch = async () => ({ ok: false, status: 500, json: async () => ({}) });
  const h = await write(ANA, bid);
  assert.equal(h.ok, true);
  assert.deepEqual({ notified: h.notified, failed: h.failed }, { notified: 1, failed: 2 });
});

test('sending again with the same handoff_id (the phone timed out) saves it once and pushes once', async () => {
  const { bid } = await setup();
  const id = '7f1c2a9e-0000-4000-8000-000000000001';
  const first = await write(ANA, bid, { handoff_id: id, items: ['Call the freezer tech back'] });
  assert.equal(first.ok, true);
  assert.equal(first.handoff.id, id);
  const again = await write(ANA, bid, { handoff_id: id, items: ['Call the freezer tech back'] });
  assert.equal(again.ok, true);
  assert.equal(again.handoff.id, id);
  assert.deepEqual({ notified: again.notified, failed: again.failed }, { notified: 0, failed: 0 });
  assert.equal(again.sent_to, 3);
  assert.equal(db.prepare('SELECT COUNT(*) AS n FROM handoffs').get().n, 1);
  assert.equal(db.prepare('SELECT COUNT(*) AS n FROM pending_items').get().n, 1);
  assert.equal(ios.pushes.length + android.pushes.length, 3);
  // Someone else (or another business) can't reuse that id.
  assert.equal((await write(LUIS, bid, { handoff_id: id })).error, 'BAD_INPUT');
});

test('Received again by the same phone (its first answer got lost) is still ok, not "already received"', async () => {
  const { bid } = await setup();
  const h = await write(ANA, bid);
  const first = await call(receive, MARTA, { business_id: bid, handoff_id: h.handoff.id });
  assert.equal(first.ok, true);
  const again = await call(receive, MARTA, { business_id: bid, handoff_id: h.handoff.id });
  assert.equal(again.ok, true);
  assert.equal(again.handoff.received_by_me, true);
  assert.equal(again.handoff.received_at, first.handoff.received_at);
  const luis = await call(receive, LUIS, { business_id: bid, handoff_id: h.handoff.id });
  assert.equal(luis.error, 'ALREADY_RECEIVED');
  assert.equal(luis.received_by_name, 'Marta');
});

test('a push or relay that never answers: the handoff still comes back in time, counted as failed', async () => {
  ios = fakeApp({ db, platform: 'ios', pushHangs: true });
  apps.ios = ios;
  const { bid } = await setup();
  globalThis.fetch = (_url, init) => new Promise((_resolve, reject) => {
    init.signal?.addEventListener('abort', () => reject(Object.assign(new Error('aborted'), { name: 'TimeoutError' })));
  });
  const started = Date.now();
  const h = await write(ANA, bid);
  assert.ok(Date.now() - started < 1000, `took ${Date.now() - started} ms`);
  assert.equal(h.ok, true);
  assert.deepEqual({ notified: h.notified, failed: h.failed }, { notified: 0, failed: 3 });
  assert.equal(db.prepare('SELECT COUNT(*) AS n FROM handoffs').get().n, 1);
});

test('the author cannot receive their own handoff', async () => {
  const { bid } = await setup();
  const h = await write(ANA, bid);
  assert.equal((await call(receive, ANA, { business_id: bid, handoff_id: h.handoff.id })).error, 'OWN_HANDOFF');
  assert.equal(db.prepare('SELECT received_at FROM handoffs').get().received_at, null);
});

test('two Received at the same time: exactly one wins, the other gets ALREADY_RECEIVED with who', async () => {
  const { bid } = await setup();
  const h = await write(ANA, bid);
  const [a, b] = await Promise.all([
    call(receive, LUIS, { business_id: bid, handoff_id: h.handoff.id }),
    call(receive, PAULA, { business_id: bid, handoff_id: h.handoff.id }),
  ]);
  const wins = [a, b].filter((r) => r.ok);
  const loses = [a, b].filter((r) => r.error === 'ALREADY_RECEIVED');
  assert.equal(wins.length, 1);
  assert.equal(loses.length, 1);
  assert.equal(loses[0].received_by_name, wins[0].handoff.received_by_name);
  assert.match(loses[0].received_at, /^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(\.\d+)?Z$/);
  assert.equal(wins[0].handoff.status, 'received');
  // And later, once more: still the first one.
  const late = await call(receive, MARTA, { business_id: bid, handoff_id: h.handoff.id });
  assert.equal(late.error, 'ALREADY_RECEIVED');
  assert.equal(late.received_by_name, wins[0].handoff.received_by_name);
});

test('status: waiting → not_received after ALERT_MINUTES (database clock); received stays received', async () => {
  const { bid } = await setup();
  const h = await write(ANA, bid);
  const get = async () => (await call(handoff, MARTA, { action: 'get', business_id: bid, handoff_id: h.handoff.id })).handoff;
  assert.equal((await get()).status, 'waiting');
  age(h.handoff.id, 1);
  assert.equal((await get()).status, 'waiting');
  age(h.handoff.id, 3);
  const late = await get();
  assert.equal(late.status, 'not_received');
  assert.equal(late.minutes_waiting, 3);
  await call(receive, LUIS, { business_id: bid, handoff_id: h.handoff.id });
  const done = await get();
  assert.equal(done.status, 'received');
  assert.equal(done.received_by_name, 'Luis');
});

test('two overdue checks at the same time: every manager alerted once, on both platforms; staff never', async () => {
  const { bid } = await setup();
  const h = await write(ANA, bid);
  ios.pushes.length = 0;
  android.pushes.length = 0;
  age(h.handoff.id, 3);
  const [a, b] = await Promise.all([
    checkOverdue.handler(ios.ctxFor({})),
    checkOverdue.handler(android.ctxFor({ business_id: bid })),
  ]);
  assert.equal(a.alerted + b.alerted, 1);
  // Managers: Paula (iOS) and Marta (Android). Ana wrote it; Luis is staff.
  assert.deepEqual(pushesTo(ios, 'Handbaton · Manager'), [404]);
  assert.deepEqual(pushesTo(android, 'Handbaton · Manager'), [202]);
  assert.equal(android.pushes[0].body, "Night → Morning was not received. Nobody confirmed Ana's handoff in 2 min.");
  // Checking again sends nothing more.
  assert.equal((await checkOverdue.handler(ios.ctxFor({}))).alerted, 0);
  assert.equal(ios.pushes.length + android.pushes.length, 2);
});

test('a manager who wrote the handoff is not alerted about it', async () => {
  const { bid } = await setup();
  const h = await write(MARTA, bid);
  ios.pushes.length = 0;
  android.pushes.length = 0;
  age(h.handoff.id, 3);
  await checkOverdue.handler(android.ctxFor({}));
  assert.deepEqual(pushesTo(ios, 'Handbaton · Manager'), [404]);
  assert.deepEqual(pushesTo(android, 'Handbaton · Manager'), []);
});

test('received before the time: no alert', async () => {
  const { bid } = await setup();
  const h = await write(ANA, bid);
  await call(receive, LUIS, { business_id: bid, handoff_id: h.handoff.id });
  ios.pushes.length = 0;
  android.pushes.length = 0;
  age(h.handoff.id, 10);
  assert.equal((await checkOverdue.handler(ios.ctxFor({}))).alerted, 0);
  assert.equal(ios.pushes.length + android.pushes.length, 0);
});

test('lazy check: a handoff list sends the overdue alert when the schedule never fired', async () => {
  const { bid } = await setup();
  const h = await write(ANA, bid);
  ios.pushes.length = 0;
  android.pushes.length = 0;
  age(h.handoff.id, 3);
  await call(handoff, LUIS, { action: 'list', business_id: bid });
  assert.deepEqual(pushesTo(android, 'Handbaton · Manager'), [202]);
  assert.deepEqual(pushesTo(ios, 'Handbaton · Manager'), [404]);
  await call(handoff, LUIS, { action: 'list', business_id: bid });
  assert.equal(ios.pushes.length + android.pushes.length, 2);
});

test('list: one database round trip when nothing is due (AppAmbit hangs overlapping database work)', async () => {
  const { bid } = await setup();
  await write(ANA, bid);
  ios.trips.n = 0;
  const l = await call(handoff, PAULA, { action: 'list', business_id: bid });
  assert.equal(l.ok, true);
  assert.equal(l.handoffs.length, 1);
  assert.equal(ios.trips.n, 1);
  assert.equal((await call(handoff, STRANGER, { action: 'list', business_id: bid })).error, 'NOT_MEMBER');
});

test('list: newest first, counts, the manager filter and the "for me" card', async () => {
  const { bid } = await setup();
  const first = await write(LUIS, bid, { from_shift: 'afternoon', to_shift: 'night' });
  await call(receive, ANA, { business_id: bid, handoff_id: first.handoff.id });
  const second = await write(ANA, bid);
  age(first.handoff.id, 600);
  age(second.handoff.id, 5);
  const third = await write(MARTA, bid, { from_shift: 'morning', to_shift: 'afternoon' });

  const all = await call(handoff, LUIS, { action: 'list', business_id: bid });
  assert.deepEqual(all.handoffs.map((h) => h.id), [third.handoff.id, second.handoff.id, first.handoff.id]);
  assert.deepEqual(all.handoffs.map((h) => h.status), ['waiting', 'not_received', 'received']);
  assert.deepEqual(all.counts, { all: 3, not_received: 1 });
  assert.equal(all.for_me.id, third.handoff.id);
  assert.equal(all.handoffs[2].by_me, true);
  assert.equal(all.handoffs[2].received_by_name, 'Ana');
  assert.equal(all.handoffs[2].received_by_me, false);
  const anaSees = await call(handoff, ANA, { action: 'list', business_id: bid });
  assert.equal(anaSees.handoffs[2].received_by_me, true);

  const nr = await call(handoff, MARTA, { action: 'list', business_id: bid, filter: 'not_received' });
  assert.deepEqual(nr.handoffs.map((h) => h.id), [second.handoff.id]);
  assert.equal(nr.handoffs[0].minutes_waiting, 5);
  // Marta wrote the newest one, so hers is "for me" = Ana's (not received yet).
  assert.equal(nr.for_me.id, second.handoff.id);
  assert.equal((await call(handoff, MARTA, { action: 'list', business_id: bid, filter: 'mine' })).error, 'BAD_INPUT');
});

test('get: the handoff with its pending items in order; unknown id is NOT_FOUND', async () => {
  const { bid } = await setup();
  const h = await write(ANA, bid, { items: ['Call the freezer tech back', 'Restock cups'] });
  const g = await call(handoff, LUIS, { action: 'get', business_id: bid, handoff_id: h.handoff.id });
  assert.equal(g.handoff.by_me, false);
  assert.deepEqual(g.handoff.items.map((i) => [i.text, i.from_shift, i.to_shift, i.author_name, i.carried]),
    [['Call the freezer tech back', 'night', 'morning', 'Ana', 0], ['Restock cups', 'night', 'morning', 'Ana', 0]]);
  const missing = await call(handoff, LUIS, { action: 'get', business_id: bid, handoff_id: 'handoff-00000000' });
  assert.equal(missing.error, 'NOT_FOUND');
});

test('items carry over until closed, close once (also two at the same time)', async () => {
  const { bid } = await setup();
  const h1 = await write(ANA, bid, { items: ['Fix the receipt printer'] });
  const h2 = await write(LUIS, bid, { from_shift: 'morning', to_shift: 'afternoon', items: ['Order more napkins'] });
  await write(MARTA, bid, { from_shift: 'afternoon', to_shift: 'night' });
  // Order by handoff time is what "carried" counts; make it unambiguous.
  age(h1.handoff.id, 20);
  age(h2.handoff.id, 10);

  const l = await call(items, PAULA, { action: 'list', business_id: bid });
  assert.deepEqual(l.open.map((i) => [i.text, i.carried, i.author_name]),
    [['Order more napkins', 1, 'Luis'], ['Fix the receipt printer', 2, 'Ana']]);
  assert.deepEqual(l.closed_today, []);

  const id = l.open[1].id;
  const [a, b] = await Promise.all([
    call(items, PAULA, { action: 'close', business_id: bid, item_id: id }),
    call(items, LUIS, { action: 'close', business_id: bid, item_id: id }),
  ]);
  assert.equal([a, b].filter((r) => r.ok).length, 1);
  const lost = [a, b].find((r) => !r.ok);
  assert.equal(lost.error, 'ALREADY_CLOSED');
  assert.equal(lost.item.closed_by_name, [a, b].find((r) => r.ok).item.closed_by_name);

  const after = await call(items, ANA, { action: 'list', business_id: bid });
  assert.deepEqual(after.open.map((i) => i.text), ['Order more napkins']);
  assert.deepEqual(after.closed_today.map((i) => i.text), ['Fix the receipt printer']);
  assert.match(after.closed_today[0].closed_at, /Z$/);
  // The handoff shows one less open item.
  const g = await call(handoff, ANA, { action: 'get', business_id: bid, handoff_id: h1.handoff.id });
  assert.equal(g.handoff.items_open, 0);
  assert.equal(g.handoff.items[0].closed_by_name, lost.item.closed_by_name);
});

test('notify refuses a wrong or missing secret, and pushes only its own platform', async () => {
  const { bid } = await setup();
  const h = await write(ANA, bid);
  android.pushes.length = 0;
  const body = { business_id: bid, kind: 'new_handoff', handoff_id: h.handoff.id };
  assert.equal((await notify.handler(android.ctxFor({ ...body, relay_secret: 'nope' }))).error, 'FORBIDDEN');
  assert.equal((await notify.handler(android.ctxFor(body))).error, 'FORBIDDEN');
  assert.equal(android.pushes.length, 0);
  const ok = await notify.handler(android.ctxFor({ ...body, relay_secret: 'relay-secret-test' }));
  assert.deepEqual(ok, { ok: true, notified: 2, failed: 0 });
  assert.deepEqual(pushesTo(android), [202, 303]);
});

test('bad input everywhere', async () => {
  const { bid } = await setup();
  assert.equal((await business.handler(ios.ctxFor({ action: 'get' }))).error, 'BAD_INPUT');
  assert.equal((await call(business, ANA, { action: 'dance' })).error, 'BAD_INPUT');
  assert.equal((await call(handoff, ANA, { action: 'dance', business_id: bid })).error, 'BAD_INPUT');
  assert.equal((await call(receive, ANA, { business_id: bid })).error, 'BAD_INPUT');
  assert.equal((await call(items, ANA, { action: 'close', business_id: bid })).error, 'BAD_INPUT');
  assert.equal((await checkOverdue.handler(ios.ctxFor({ business_id: 'x' }))).error, 'BAD_INPUT');
});
