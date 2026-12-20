import 'dotenv/config';
import { z } from 'zod';

const schema = z.object({
  PORT: z.coerce.number().default(3000),
  HOST: z.string().default('0.0.0.0'),
  DATABASE_URL: z.string().default('postgres://postgres:postgres@localhost:5432/combatentes-local'),
  JWT_SECRET: z.string().min(32, 'JWT_SECRET precisa ter ao menos 32 caracteres'),
  RECONNECT_TIMEOUT_S: z.coerce.number().default(60),
  SCOUT_LONG_ATTACK: z.enum(['true', 'false']).default('true').transform((v) => v === 'true'),
});

export const config = schema.parse(process.env);
