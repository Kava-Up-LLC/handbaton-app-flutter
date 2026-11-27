// ---- receive
// In:  { device_id, business_id, handoff_id }
// Out: { ok, handoff } · OWN_HANDOFF · { ok: false, error: "ALREADY_RECEIVED", received_by_name, received_at }
// Received once (spec §2 rule 6): ONE conditional UPDATE … WHERE received_at IS NULL. Never check-then-write.

export const handler = async (ctx) => {
  const b = input(ctx);
  if (!validId(b.device_id) || !validId(b.business_id) || !validId(b.handoff_id)) return fail('BAD_INPUT');
  const me = await memberOf(ctx, b.business_id, b.device_id);
  if (!me) return fail('NOT_MEMBER');

  const claimed = await run(ctx,
    `UPDATE handoffs SET received_by = ?, received_by_name = ?, received_at = ${NOW}
     WHERE id = ? AND business_id = ? AND author_device <> ? AND received_at IS NULL`,
    [b.device_id, me.name, b.handoff_id, b.business_id, b.device_id]);

  const h = await readHandoff(ctx, b.business_id, b.handoff_id);
  if (!h) return fail('NOT_FOUND');
  // This phone already has it (a retry after its first answer got lost): same answer as the first time.
  if (claimed > 0 || h.received_by === b.device_id) return { ok: true, handoff: handoffJson(h, b.device_id) };
  if (h.author_device === b.device_id) return fail('OWN_HANDOFF');
  return fail('ALREADY_RECEIVED', { received_by_name: h.received_by_name, received_at: iso(h.received_at) });
};
