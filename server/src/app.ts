import cors from '@fastify/cors';
import jwt from '@fastify/jwt';
import websocket from '@fastify/websocket';
import Fastify from 'fastify';
import { z } from 'zod';
import { hashPassword, verifyPassword } from './auth.js';
import type { Repo } from './db/repo.js';
import { Board } from './game/board.js';
import { COUNTS } from './game/types.js';
import { clientMessage, GameManager } from './game/manager.js';

export interface AppOptions {
  repo: Repo;
  manager: GameManager;
  jwtSecret: string;
  logger?: boolean;
}

declare module '@fastify/jwt' {
  interface FastifyJWT {
    payload: { sub: string; username: string };
    user: { sub: string; username: string };
  }
}

const credentials = z.object({
  username: z.string().trim().toLowerCase().regex(/^[a-z0-9_]{3,20}$/, 'Use 3 a 20 caracteres: letras, números ou _.'),
  password: z.string().min(8).max(128),
});

const formation = z.object({
  name: z.string().trim().min(1).max(40).regex(/^[^\x00-\x1f\x7f]+$/),
  replace: z.boolean().default(false),
  cells: z.array(z.number().int().min(1).max(COUNTS.length - 1)).length(40).refine((cells) => {
    if (!COUNTS.every((n, type) => cells.filter((v) => v === type).length === n)) return false;
    const board = new Board();
    board.place('blue', cells.map((type, id) => ({ type, id, team: 'blue' })));
    return board.canMove('blue');
  }),
}).strict();

const savedFormation = formation.pick({ name: true, cells: true });
const editFormation = z.discriminatedUnion('action', [
  savedFormation.extend({ action: z.literal('rename'), newName: formation.shape.name }),
  savedFormation.extend({ action: z.literal('delete') }),
]);

export async function buildApp({ repo, manager, jwtSecret, logger = false }: AppOptions) {
  const app = Fastify({ logger });
  await app.register(cors, { origin: true });
  await app.register(jwt, { secret: jwtSecret, sign: { expiresIn: '7d' } });
  await app.register(websocket);

  const issue = (u: { id: string; username: string }) => app.jwt.sign({ sub: u.id, username: u.username });
  const authenticate = async (req: import('fastify').FastifyRequest) => {
    await req.jwtVerify();
  };

  app.get('/health', async () => ({ ok: true }));

  app.post('/auth/register', async (req, reply) => {
    const body = credentials.safeParse(req.body);
    if (!body.success) return reply.code(400).send({ error: 'invalid_body', message: body.error.issues[0]?.message });
    const user = await repo.createUser(body.data.username, await hashPassword(body.data.password));
    if (!user) return reply.code(409).send({ error: 'username_taken', message: 'Nome de usuário já existe.' });
    return reply.code(201).send({ token: issue(user), user: { id: user.id, username: user.username } });
  });

  app.post('/auth/login', async (req, reply) => {
    const body = credentials.safeParse(req.body);
    const bad = () => reply.code(401).send({ error: 'invalid_credentials', message: 'Usuário ou senha inválidos.' });
    if (!body.success) return bad();
    const user = await repo.findUserByName(body.data.username);
    if (!user || !(await verifyPassword(body.data.password, user.passwordHash))) return bad();
    return { token: issue(user), user: { id: user.id, username: user.username } };
  });

  app.get('/me', { preHandler: authenticate }, async (req) => ({ id: req.user.sub, username: req.user.username }));

  app.get('/formations', { preHandler: authenticate }, async (req, reply) => {
    reply.header('Cache-Control', 'private, no-store');
    return { formations: await repo.listFormations(req.user.sub) };
  });

  app.post('/formations', { preHandler: authenticate }, async (req, reply) => {
    const body = formation.safeParse(req.body);
    if (!body.success) return reply.code(400).send({ message: 'Nome ou formação inválida.' });
    const { name, cells, replace } = body.data;
    if (!await repo.saveFormation(req.user.sub, name, cells, replace))
      return reply.code(409).send({ message: 'Já existe uma formação com este nome.' });
    return { name };
  });

  app.post('/formations/edit', { preHandler: authenticate }, async (req, reply) => {
    const body = editFormation.safeParse(req.body);
    if (!body.success) return reply.code(400).send({ message: 'Nome ou formação inválida.' });
    const edit = body.data;
    const result = await repo.editFormation(req.user.sub, edit.name, edit.cells,
      edit.action === 'rename' ? edit.newName : undefined);
    if (result === 'stale') return reply.code(412).send({ message: 'A formação mudou ou foi excluída. Atualize a lista.' });
    if (result === 'duplicate') return reply.code(409).send({ message: 'Já existe uma formação com este nome.' });
    return { ok: true };
  });

  app.get('/matches', { preHandler: authenticate }, async (req) => ({ matches: await repo.listMatchesForUser(req.user.sub) }));

  app.get('/matches/:id', { preHandler: authenticate }, async (req, reply) => {
    const { id } = z.object({ id: z.string().uuid() }).parse(req.params);
    const found = await repo.getMatch(id);
    if (!found || (found.match.blueUserId !== req.user.sub && found.match.redUserId !== req.user.sub))
      return reply.code(404).send({ error: 'not_found' });
    const { blueSetup, redSetup, ...match } = found.match;
    // Posicionamentos só são revelados depois que a partida termina.
    const revealed = found.match.status === 'finished' ? { blueSetup, redSetup } : {};
    return { match: { ...match, ...revealed }, moves: found.moves };
  });

  // WebSocket: ws://host/ws?token=<jwt>
  app.get('/ws', { websocket: true }, async (socket, req) => {
    let player: { id: string; username: string };
    try {
      const token = z.object({ token: z.string() }).parse(req.query).token;
      const payload = app.jwt.verify<{ sub: string; username: string }>(token);
      player = { id: payload.sub, username: payload.username };
    } catch {
      socket.close(4401, 'unauthorized');
      return;
    }
    const conn = {
      send: (m: unknown) => socket.readyState === socket.OPEN && socket.send(JSON.stringify(m)),
      close: () => socket.close(4000, 'replaced'),
    };
    manager.connect(player, conn);
    socket.on('message', (raw: Buffer) => {
      let parsed;
      try {
        parsed = clientMessage.safeParse(JSON.parse(raw.toString()));
      } catch {
        parsed = null;
      }
      if (!parsed?.success) return conn.send({ type: 'error', code: 'bad_message', message: 'Mensagem inválida.' });
      void manager.handle(player, parsed.data);
    });
    socket.on('close', () => manager.disconnect(player.id, conn));
  });

  return app;
}
