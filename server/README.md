# Combatentes: servidor multiplayer

Fastify 5 + WebSocket, Postgres e Drizzle ORM. O servidor é autoritativo: guarda o estado completo,
valida cada jogada (porta de `core/board_logic.gd`) e só envia ao cliente as patentes que ele pode ver.

## Rodar

```bash
docker compose up -d        # Postgres em localhost:5432 (banco combatentes-local)
cp .env.example .env        # ajuste JWT_SECRET
npm install
npm run dev                 # aplica as migrações e sobe em http://localhost:3000
npm test                    # testes (os de integração usam o Postgres local)
```

Mudou `src/db/schema.ts`? Rode `npm run db:generate` e commite a pasta `drizzle/`.

## HTTP

| Rota | Auth | Descrição |
| --- | --- | --- |
| `POST /auth/register` `{username, password}` | não | Cria conta (usuário 3-20 chars `a-z0-9_`, senha 8+). Retorna `{token, user}` |
| `POST /auth/login` | não | Retorna `{token, user}` |
| `GET /me` | Bearer | Usuário do token |
| `GET /matches` | Bearer | Últimas partidas do jogador |
| `GET /matches/:id` | Bearer | Partida e jogadas (posicionamentos só após o fim) |
| `GET /health` | não | Healthcheck |

## WebSocket: `ws://host:3000/ws?token=<jwt>`

Mensagens JSON. Coordenadas canônicas: `x` 0..9 (colunas), `y` 0..9 (linhas). **Azul** ocupa as linhas
6..9 e começa; **Vermelho** ocupa as linhas 0..3. O cliente vermelho pode espelhar a tela. O tabuleiro
é um array de 100 posições, índice `y*10 + x`.

### Cliente → servidor

| `type` | Campos | Efeito |
| --- | --- | --- |
| `queue_join` / `queue_leave` | | Entra/sai da fila de matchmaking |
| `room_create` | | Cria sala; responde `{type:"room", code}` |
| `room_join` | `code` | Entra na sala do amigo (o criador é Azul) |
| `room_cancel` | | Cancela a sala criada |
| `setup_shuffle` | | Sorteia seu exército de novo |
| `setup_swap` | `a`, `b` (`{x,y}`) | Troca duas fichas suas |
| `setup_ready` | | Confirma. Com os dois confirmados, a partida começa |
| `move` | `from`, `to` | Jogada (movimento ou ataque) |
| `resign` | | Desiste |
| `sync` | | Pede o `state` atual |

### Servidor → cliente

- `hello` `{user}`: logo após conectar.
- `queue` `{status: "waiting"|"left"}`, `room` `{code}`.
- `state` `{matchId, opponent:{id,username}, view}`: snapshot completo. `view` = `{phase: "setup"|"playing"|"finished", team, turn, ply, ready:{self,opponent}, board, winner, reason}`.
  Cada célula é `null` ou `{id, team, type?}`. `type` (1..12) só vem nas suas fichas; ao fim da
  partida vem em todas. `winner`: `blue|red|draw`; `reason`: `flag|no_moves|resign|abandon`.
- `move` `{move:{ply, team, from, to, attackerType, defenderType, outcome, message}}`: enviado aos dois antes do
  `state`. Em combate, as duas patentes aparecem aqui para o duelo; depois voltam a ficar ocultas no `state`.
  `outcome`: `move|attacker_wins|defender_wins|tie`.
- `opponent_connection` `{connected, timeoutSeconds?}`.
- `error` `{code, message}`.

### Reconexão

Ao reconectar com o mesmo token, o servidor envia o `state` da partida em andamento. Se o jogador não
voltar em `RECONNECT_TIMEOUT_S` (padrão 60), perde por `abandon`. Após reinício do servidor, partidas em
andamento são reconstruídas do banco (posicionamentos + jogadas). Partidas ainda em posicionamento
viram `abandoned`.

## Estrutura

- `src/game/board.ts`, `match.ts`: regras e máquina de estados (puras, sem I/O).
- `src/game/manager.ts`: fila, salas, conexões, timers e persistência.
- `src/db/`: schema Drizzle (`users`, `matches`, `moves`), repositório e migrações.
- `src/app.ts`: rotas HTTP e endpoint WebSocket.
