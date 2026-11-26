// ---- check_overdue
// Trigger: Schedule every 5 minutes (one app) + HTTP to run it by hand.
// In:  { business_id? }
// Out: { ok, alerted }
// Every handoff older than ALERT_MINUTES with no Received and no alert yet is claimed with ONE conditional
// UPDATE and every manager gets one push, on both platforms. The same check runs on every `handoff` list.

export const handler = async (ctx) => {
  const b = input(ctx);
  const businessId = b.business_id ?? null;
  if (businessId !== null && !validId(businessId)) return fail('BAD_INPUT');
  const alerted = await checkOverdue(ctx, businessId);
  return { ok: true, alerted };
};
