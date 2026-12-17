// Ejecuta migraciones + seed + tests SQL contra un Postgres local limpio.
// Uso: node supabase/tests/run.mjs   (DATABASE_URL opcional; por defecto postgres local)
import { readFileSync, readdirSync } from "node:fs";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";
import pg from "pg";

const here = dirname(fileURLToPath(import.meta.url));
const root = join(here, "..");
const adminUrl = process.env.DATABASE_URL ?? "postgres://postgres:postgres@localhost:5432/postgres";
const dbName = "recordcl_test";

const admin = new pg.Client({ connectionString: adminUrl });
await admin.connect();
await admin.query(`drop database if exists ${dbName} with (force)`);
await admin.query(`create database ${dbName}`);
await admin.end();

const url = new URL(adminUrl);
url.pathname = `/${dbName}`;
const db = new pg.Client({ connectionString: url.toString() });
await db.connect();

async function runFile(path) {
  try {
    await db.query(readFileSync(path, "utf8"));
  } catch (e) {
    console.error(`\n✗ Error en ${path}:\n  ${e.message}${e.where ? `\n  ${e.where}` : ""}`);
    process.exit(1);
  }
}

await runFile(join(here, "_supabase_stub.sql"));
const migrations = readdirSync(join(root, "migrations")).filter((f) => f.endsWith(".sql")).sort();
for (const m of migrations) await runFile(join(root, "migrations", m));
console.log(`✓ ${migrations.length} migraciones aplicadas`);
await runFile(join(root, "seed.sql"));
console.log("✓ seed cargado");
await runFile(join(here, "_helpers.sql"));

// Cada archivo *.test.sql se divide en bloques "-- test: nombre"; cada bloque corre en su propia transacción.
const files = readdirSync(here).filter((f) => f.endsWith(".test.sql")).sort();
let passed = 0, failed = 0;
for (const f of files) {
  const src = readFileSync(join(here, f), "utf8");
  const blocks = src.split(/^-- test: /m).slice(1);
  console.log(`\n${f}`);
  for (const b of blocks) {
    const [name, ...rest] = b.split("\n");
    try {
      await db.query("begin");
      await db.query(rest.join("\n"));
      console.log(`  ✓ ${name.trim()}`);
      passed++;
    } catch (e) {
      console.log(`  ✗ ${name.trim()}\n      ${e.message}`);
      failed++;
    } finally {
      await db.query("rollback");
    }
  }
}
console.log(`\n${passed} pasaron, ${failed} fallaron`);
await db.end();
process.exit(failed ? 1 : 0);
