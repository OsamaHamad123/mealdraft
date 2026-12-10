import { PGlite } from "@electric-sql/pglite";
import type { CallSql } from "../guards/quota.ts";

const migrations = new URL("../../../migrations/", import.meta.url);

/**
 * A real Postgres inside this process, with the real migrations. It has the
 * same roles as Supabase, so a forgotten permission fails here too.
 */
export async function openDatabase(folder?: string) {
  const db = await PGlite.create(folder);
  const done = await db.query(
    "select 1 from pg_roles where rolname = 'service_role'",
  );
  if (done.rows.length === 0) {
    await db.exec(`
      create role anon; create role authenticated;
      create role service_role bypassrls;
      grant usage on schema public to anon, authenticated, service_role;
    `);
    const files = [...Deno.readDirSync(migrations)].map((file) => file.name);
    for (const file of files.sort()) {
      await db.exec(await Deno.readTextFile(new URL(file, migrations)));
    }
  }
  return db;
}

export function sqlAs(
  db: PGlite,
  role: "service_role" | "anon" = "service_role",
): CallSql {
  return (name, args) =>
    db.transaction(async (tx) => {
      await tx.exec(`set local role ${role}`);
      const names = Object.keys(args);
      const list = names.map((arg, i) => `${arg} => $${i + 1}`).join(", ");
      const result = await tx.query<{ value: unknown }>(
        `select public.${name}(${list}) as value`,
        Object.values(args),
      );
      return result.rows[0]?.value;
    });
}
