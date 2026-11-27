// ---- business
// In:  { device_id, action: "create" | "join" | "peek" | "get", name?, my_name?, role?, code?, business_id?, platform }
// Out: create { ok, business_id, code } · peek { ok, name, created_by_name, members } · join { ok, business_id }
//      get { ok, business: { id, name, code }, me: { name, role }, members: [{ name, role }] }
// create / join / get also save this phone's AppAmbit consumer id and platform, so pushes reach it.

export const newCode = () => {
  let code = '';
  for (let i = 0; i < CODE_LENGTH; i++) code += CODE_CHARS[Math.floor(Math.random() * CODE_CHARS.length)];
  return code;
};

const consumerId = (ctx) => (ctx.consumer?.id == null ? null : String(ctx.consumer.id));
// The phone says which platform it is; the app the function runs in is the fallback.
const platformOf = (ctx, v) => (PLATFORMS.includes(v) ? v : thisPlatform(ctx) ?? 'ios');

const findByCode = async (ctx, raw) => {
  const code = cleanCode(raw);
  if (code.length !== CODE_LENGTH) return null;
  const [b] = await q(ctx, 'SELECT id, name, code, created_by FROM businesses WHERE code = ?', [code]);
  return b ?? null;
};

// Joining again from the same phone updates name / role / platform: never a second row.
const upsertMember = (ctx, businessId, deviceId, name, role, platform) => run(ctx,
  `INSERT INTO members (business_id, device_id, name, role, platform, consumer_id, joined_at)
   VALUES (?, ?, ?, ?, ?, ?, ${NOW})
   ON CONFLICT (business_id, device_id) DO UPDATE SET
     name = excluded.name, role = excluded.role, platform = excluded.platform,
     consumer_id = COALESCE(excluded.consumer_id, members.consumer_id)`,
  [businessId, deviceId, name, role, platform, consumerId(ctx)]);

const create = async (ctx, b) => {
  const name = oneLine(b.name, 1, 40);
  const myName = oneLine(b.my_name, 1, 20);
  const role = b.role == null ? 'manager' : b.role;
  if (!name || !myName || !ROLES.includes(role)) return fail('BAD_INPUT');
  const id = randomUUID();
  // The code is UNIQUE: on the (rare) clash, draw again.
  for (let attempt = 0; attempt < 8; attempt++) {
    const code = newCode();
    try {
      await run(ctx, `INSERT INTO businesses (id, code, name, created_by, created_at) VALUES (?, ?, ?, ?, ${NOW})`,
        [id, code, name, b.device_id]);
    } catch (e) {
      if (/unique/i.test(String(e?.message ?? e))) continue;
      throw e;
    }
    await upsertMember(ctx, id, b.device_id, myName, role, platformOf(ctx, b.platform));
    return { ok: true, business_id: id, code };
  }
  return fail('BAD_INPUT');
};

const peek = async (ctx, b) => {
  const biz = await findByCode(ctx, b.code);
  if (!biz) return fail('NOT_FOUND');
  const [creator] = await q(ctx, 'SELECT name FROM members WHERE business_id = ? AND device_id = ?',
    [biz.id, biz.created_by]);
  const [count] = await q(ctx, 'SELECT COUNT(*) AS n FROM members WHERE business_id = ?', [biz.id]);
  return { ok: true, name: biz.name, created_by_name: creator?.name ?? null, members: Number(count?.n ?? 0) };
};

const join = async (ctx, b) => {
  const myName = oneLine(b.my_name, 1, 20);
  const role = b.role == null ? 'staff' : b.role;
  if (!myName || !ROLES.includes(role)) return fail('BAD_INPUT');
  const biz = await findByCode(ctx, b.code);
  if (!biz) return fail('NOT_FOUND');
  await upsertMember(ctx, biz.id, b.device_id, myName, role, platformOf(ctx, b.platform));
  return { ok: true, business_id: biz.id };
};

// Every phone calls this on start and every 30 s, so it is one batch: keep the push address current
// (spec §4.1; a no-op for a non-member) and read me, the business and its members.
const get = async (ctx, b) => {
  const [, [me], [biz], members] = await qMany(ctx, [
    [`UPDATE members SET consumer_id = COALESCE(?, consumer_id), platform = COALESCE(?, platform)
      WHERE business_id = ? AND device_id = ?`,
    [consumerId(ctx), PLATFORMS.includes(b.platform) ? b.platform : null, b.business_id, b.device_id]],
    ['SELECT name, role FROM members WHERE business_id = ? AND device_id = ?', [b.business_id, b.device_id]],
    ['SELECT id, name, code FROM businesses WHERE id = ?', [b.business_id]],
    ['SELECT name, role FROM members WHERE business_id = ? ORDER BY joined_at, name', [b.business_id]],
  ]);
  if (!me) return fail('NOT_MEMBER');
  if (!biz) return fail('NOT_FOUND');
  return {
    ok: true,
    business: { id: biz.id, name: biz.name, code: biz.code },
    me: { name: me.name, role: me.role },
    members: members.map((m) => ({ name: m.name, role: m.role })),
  };
};

export const handler = async (ctx) => {
  const b = input(ctx);
  if (!validId(b.device_id)) return fail('BAD_INPUT');
  switch (b.action) {
    case 'create': return create(ctx, b);
    case 'peek': return peek(ctx, b);
    case 'join': return join(ctx, b);
    case 'get': return validId(b.business_id) ? get(ctx, b) : fail('BAD_INPUT');
    default: return fail('BAD_INPUT');
  }
};
