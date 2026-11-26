// ---- notify (the relay)
// In:  { business_id, kind: "new_handoff" | "overdue", handoff_id, relay_secret }
// Out: { ok, notified, failed } · FORBIDDEN
// ctx.appambit.push only reaches phones of the AppAmbit app the function runs in, and Handbaton has one app
// per platform. So the function that triggers a push calls THIS function in the other app for the members
// on that platform (spec §4.1). Phones never call it: it needs RELAY_SECRET, which only lives in secrets.

export const handler = async (ctx) => {
  const b = input(ctx);
  const expected = ctx.secrets?.RELAY_SECRET ?? ctx.env?.RELAY_SECRET;
  if (!expected || b.relay_secret !== expected) return fail('FORBIDDEN');
  if (!validId(b.business_id) || !validId(b.handoff_id) || !['new_handoff', 'overdue'].includes(b.kind)) {
    return fail('BAD_INPUT');
  }
  const platform = thisPlatform(ctx);
  if (!platform) return fail('BAD_INPUT');
  const h = await readHandoff(ctx, b.business_id, b.handoff_id);
  if (!h) return fail('NOT_FOUND');
  const list = await recipients(ctx, b.kind, h, platform);
  const { notified, failed } = await pushEach(ctx, list, pushMessage(b.kind, h, alertMinutes(ctx)),
    { open: 'handoff', id: String(h.id), kind: b.kind });
  return { ok: true, notified, failed };
};
