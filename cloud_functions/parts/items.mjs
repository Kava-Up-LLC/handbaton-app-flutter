// ---- items
// In:  { device_id, business_id, action: "list" | "close", item_id? }
// Out: list { ok, open: [Item], closed_today: [Item] } · close { ok, item } · ALREADY_CLOSED (with the item)
// Open items carry over until someone closes them; closing records who and when, once (spec §2 rule 9).

const list = async (ctx, b) => {
  const open = await q(ctx,
    `SELECT ${ITEM_COLUMNS} FROM pending_items p JOIN handoffs h ON h.id = p.handoff_id
     WHERE p.business_id = ? AND p.closed_at IS NULL
     ORDER BY h.created_at DESC, p.position`,
    [b.business_id]);
  // "Today" without knowing the phone's time zone: closed in the last 24 hours.
  const closed = await q(ctx,
    `SELECT ${ITEM_COLUMNS} FROM pending_items p JOIN handoffs h ON h.id = p.handoff_id
     WHERE p.business_id = ? AND p.closed_at IS NOT NULL AND julianday(p.closed_at) >= julianday('now') - 1
     ORDER BY p.closed_at DESC`,
    [b.business_id]);
  return { ok: true, open: open.map(itemJson), closed_today: closed.map(itemJson) };
};

const readItem = async (ctx, businessId, itemId) => {
  const [i] = await q(ctx,
    `SELECT ${ITEM_COLUMNS} FROM pending_items p JOIN handoffs h ON h.id = p.handoff_id
     WHERE p.id = ? AND p.business_id = ?`,
    [itemId, businessId]);
  return i ?? null;
};

const close = async (ctx, b, me) => {
  if (!validId(b.item_id)) return fail('BAD_INPUT');
  const closed = await run(ctx,
    `UPDATE pending_items SET closed_by_name = ?, closed_at = ${NOW}
     WHERE id = ? AND business_id = ? AND closed_at IS NULL`,
    [me.name, b.item_id, b.business_id]);
  const item = await readItem(ctx, b.business_id, b.item_id);
  if (!item) return fail('NOT_FOUND');
  if (closed !== 1) return fail('ALREADY_CLOSED', { item: itemJson(item) });
  return { ok: true, item: itemJson(item) };
};

export const handler = async (ctx) => {
  const b = input(ctx);
  if (!validId(b.device_id) || !validId(b.business_id)) return fail('BAD_INPUT');
  const me = await memberOf(ctx, b.business_id, b.device_id);
  if (!me) return fail('NOT_MEMBER');
  switch (b.action) {
    case 'list': return list(ctx, b);
    case 'close': return close(ctx, b, me);
    default: return fail('BAD_INPUT');
  }
};
