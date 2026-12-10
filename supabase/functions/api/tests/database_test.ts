import { assertEquals, assertRejects } from "@std/assert";
import { Quota } from "../guards/quota.ts";
import { openDatabase, sqlAs } from "../testing/database.ts";

const me = { device: "d1", ip: "i1" };

Deno.test("the public key can't read, write or run anything", async () => {
  const db = await openDatabase();
  for (
    const table of [
      "app_settings",
      "quota_counters",
      "usage_daily",
      "answer_reports",
    ]
  ) {
    await assertRejects(
      () =>
        db.transaction(async (tx) => {
          await tx.exec("set local role anon");
          await tx.query(`select * from ${table}`);
        }),
      Error,
      "permission denied",
    );
  }
  const asVisitor = new Quota(sqlAs(db, "anon"));
  await assertRejects(
    () => asVisitor.take("photo", me),
    Error,
    "permission denied",
  );
  await assertRejects(
    () => asVisitor.finish("photo", me, false, { input: 0, output: 0 }),
    Error,
    "permission denied",
  );
  await assertRejects(
    () => asVisitor.status("photo", me),
    Error,
    "permission denied",
  );
  await assertRejects(
    () => asVisitor.saveReport({ kind: "chat", reason: "wrong", answer: "x" }),
    Error,
    "permission denied",
  );
});

Deno.test("yesterday's uses don't count today, old rows are removed", async () => {
  const db = await openDatabase();
  await db.exec(`
    insert into quota_counters values
      (public.utc_today() - 1, 'photo', 'device', 'd1', 5),
      (public.utc_today() - 1, 'photo', 'app', 'all', 60),
      (public.utc_today() - 8, 'photo', 'app', 'all', 60)
  `);
  const quota = new Quota(sqlAs(db));
  assertEquals(await quota.take("photo", me), { outcome: "allowed", left: 4 });
  const days = await db.query(
    "select distinct public.utc_today() - day as age from quota_counters order by 1",
  );
  assertEquals(days.rows, [{ age: 0 }, { age: 1 }]);
});

Deno.test("a refund never goes below zero", async () => {
  const quota = new Quota(sqlAs(await openDatabase()));
  await quota.take("photo", me);
  for (let i = 0; i < 3; i++) {
    await quota.finish("photo", me, false, { input: 0, output: 0 });
  }
  assertEquals(await quota.status("photo", me), { aiEnabled: true, left: 5 });
});

Deno.test("app_settings can't get a second row", async () => {
  const db = await openDatabase();
  await assertRejects(() =>
    db.exec("insert into app_settings values (false, true)")
  );
  await assertRejects(() =>
    db.exec("insert into app_settings values (true, true)")
  );
});
