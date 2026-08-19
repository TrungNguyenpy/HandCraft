import "dotenv/config";
import { defineConfig } from "prisma/config";

export default defineConfig({
  schema: "prisma/schema.prisma",
  migrations: {
    path: "prisma/migrations",
  },
  datasource: {
    url: process.env["DATABASE_URL"]!,
  },
  // Bổ sung cấu hình seed chuẩn Prisma v6:
  seed: {
    run: "npx tsx prisma/seed.ts",
  },
});