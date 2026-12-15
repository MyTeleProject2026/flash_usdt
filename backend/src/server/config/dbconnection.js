import pg from "pg";
const { Pool } = pg;

if (!process.env.DATABASE_URL) throw new Error("DATABASE_URL is not configured.");
const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  ssl: { rejectUnauthorized: true },
  max: 5,
  idleTimeoutMillis: 30000,
  connectionTimeoutMillis: 10000
});
pool.on("error", (error) => console.error("Unexpected PostgreSQL pool error:", error.message));

export async function query(text, params = []) {
  return pool.query(text, params);
}
export default async function connectDb() {
  const result = await pool.query("SELECT current_database() AS database, NOW() AS connected_at");
  console.log("Neon PostgreSQL connected:", result.rows[0].database);
}
