// ---- handoff
// In:  { device_id, business_id, action: "create" | "list" | "get", from_shift?, to_shift?, note?, incident?,
//        items?: [text], filter?: "all" | "not_received", handoff_id? }
// Out: create { ok, handoff, notified, failed } — pushes "New handoff from Ana" to everyone else (F3).
//        The phone sends its own handoff_id, so a Send repeated after a timeout returns the saved handoff
//        (no second row, no second push).
//      list   { ok, handoffs, counts: { all, not_received }, for_me } — runs the lazy overdue check first
//      get    { ok, handoff } — with its pending items

const MAX_ITEMS = 10;

// "Sent to 4 people": everyone in the business but the author, counted now (the phone's list can be old).
const othersIn = async (ctx, b) => {
  const [r] = await q(ctx, 'SELECT COUNT(*) AS n FROM members WHERE business_id = ? AND device_id <> ?',
    [b.business_id, b.device_id]);
  return Number(r?.n ?? 0);
};

const create = async (ctx, b, me) => {
  const note = text(b.note, 1, 500);
  const from = b.from_shift;
  const to = b.to_shift;
  const items = b.items == null ? [] : b.items;
  if (!note || !SHIFTS.includes(from) || !SHIFTS.includes(to) || from === to) return fail('BAD_INPUT');
  if (!Array.isArray(items) || items.length > MAX_ITEMS) return fail('BAD_INPUT');
  const clean = items.map((t) => oneLine(t, 1, 80));
  if (clean.some((t) => t === null)) return fail('BAD_INPUT');

  if (b.handoff_id != null && !validId(b.handoff_id)) return fail('BAD_INPUT');
  const id = b.handoff_id ?? randomUUID();
  const inserted = await q(ctx,
    `INSERT INTO handoffs (id, business_id, from_shift, to_shift, note, incident, author_device, author_name, created_at)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ${NOW}) ON CONFLICT(id) DO NOTHING RETURNING id`,
    [id, b.business_id, from, to, note, b.incident === true ? 1 : 0, b.device_id, me.name]);
  if (inserted.length === 0) {
    const saved = await readHandoff(ctx, b.business_id, id);
    if (!saved || saved.author_device !== b.device_id) return fail('BAD_INPUT');
    return { ok: true, handoff: handoffJson(saved, b.device_id), notified: 0, failed: 0, sent_to: await othersIn(ctx, b) };
  }
  for (let i = 0; i < clean.length; i++) {
    await run(ctx,
      `INSERT INTO pending_items (id, business_id, handoff_id, text, position, created_at)
       VALUES (?, ?, ?, ?, ?, ${NOW})`,
      [randomUUID(), b.business_id, id, clean[i], i]);
  }
  const h = await readHandoff(ctx, b.business_id, id);
  const { notified, failed } = await fanOut(ctx, 'new_handoff', h);
  return { ok: true, handoff: handoffJson(h, b.device_id), notified, failed, sent_to: await othersIn(ctx, b) };
};

// Every phone calls this every 5 s, so all its reads go in ONE batch: membership, the lazy overdue check
// (spec §4.2: schedule triggers may never fire, but some phone of the team is polling), the list, the counts
// and "for you". Only a due alert (rare) needs more round trips.
const list = async (ctx, b) => {
  const filter = b.filter ?? 'all';
  if (!['all', 'not_received'].includes(filter)) return fail('BAD_INPUT');
  const minutes = alertMinutes(ctx);
  const notReceived = `h.received_at IS NULL AND ${isLate('h.created_at')}`;
  const [member, due, rows50, [counts], [mine]] = await qMany(ctx, [
    ['SELECT 1 AS yes FROM members WHERE business_id = ? AND device_id = ?', [b.business_id, b.device_id]],
    overdueQuery(ctx, b.business_id),
    [`SELECT ${HANDOFF_COLUMNS} FROM handoffs h WHERE h.business_id = ?
      ${filter === 'not_received' ? `AND ${notReceived}` : ''}
      ORDER BY h.created_at DESC LIMIT 50`,
    filter === 'not_received' ? [minutes, b.business_id, minutes] : [minutes, b.business_id]],
    [`SELECT COUNT(*) AS all_n, COALESCE(SUM(CASE WHEN ${notReceived} THEN 1 ELSE 0 END), 0) AS nr
      FROM handoffs h WHERE h.business_id = ?`, [minutes, b.business_id]],
    // For you: the newest handoff someone else wrote that nobody has received yet.
    [`SELECT ${HANDOFF_COLUMNS} FROM handoffs h
      WHERE h.business_id = ? AND h.author_device <> ? AND h.received_at IS NULL
      ORDER BY h.created_at DESC LIMIT 1`, [minutes, b.business_id, b.device_id]],
  ]);
  if (member.length === 0) return fail('NOT_MEMBER');
  if (due.length > 0) {
    try {
      await alertDue(ctx, due);
    } catch (e) {
      log(ctx, 'overdue check failed', String(e?.code ?? e?.message ?? e));
    }
  }
  return {
    ok: true,
    handoffs: rows50.map((h) => handoffJson(h, b.device_id)),
    counts: { all: Number(counts?.all_n ?? 0), not_received: Number(counts?.nr ?? 0) },
    for_me: mine ? handoffJson(mine, b.device_id) : null,
  };
};

// Also one batch: membership, the handoff and its items (opened from a notification while others poll).
const get = async (ctx, b) => {
  if (!validId(b.handoff_id)) return fail('BAD_INPUT');
  const [member, [h], items] = await qMany(ctx, [
    ['SELECT 1 AS yes FROM members WHERE business_id = ? AND device_id = ?', [b.business_id, b.device_id]],
    [`SELECT ${HANDOFF_COLUMNS} FROM handoffs h WHERE h.id = ? AND h.business_id = ?`,
      [alertMinutes(ctx), b.handoff_id, b.business_id]],
    [`SELECT ${ITEM_COLUMNS} FROM pending_items p JOIN handoffs h ON h.id = p.handoff_id
      WHERE p.handoff_id = ? AND p.business_id = ? ORDER BY p.position`, [b.handoff_id, b.business_id]],
  ]);
  if (member.length === 0) return fail('NOT_MEMBER');
  if (!h) return fail('NOT_FOUND');
  return { ok: true, handoff: { ...handoffJson(h, b.device_id), items: items.map(itemJson) } };
};

export const handler = async (ctx) => {
  const b = input(ctx);
  if (!validId(b.device_id) || !validId(b.business_id)) return fail('BAD_INPUT');
  // list and get check membership inside their one batch.
  if (b.action === 'list') return list(ctx, b);
  if (b.action === 'get') return get(ctx, b);
  const me = await memberOf(ctx, b.business_id, b.device_id);
  if (!me) return fail('NOT_MEMBER');
  switch (b.action) {
    case 'create': return create(ctx, b, me);
    default: return fail('BAD_INPUT');
  }
};
