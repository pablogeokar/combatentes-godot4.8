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
| `GET /formations` | Bearer | Lista as formações da conta autenticada em `formations`, com `name` e `cells` |
| `POST /formations` | Bearer | Salva `{name, cells, replace?}`. Um nome já usado retorna 409 até que o jogador confirme com `replace: true` |
| `POST /formations/edit` | Bearer | Envie `{action: "rename", name, newName, cells}` para renomear ou `{action: "delete", name, cells}` para excluir. Retorna 409 para nome ocupado e 412 se a formação mudou desde a leitura. |
| `GET /matches` | Bearer | Últimas partidas do jogador |
| `GET /matches/:id` | Bearer | Partida e jogadas (posicionamentos só após o fim) |
| `GET /health` | não | Healthcheck |

Cada formação tem um nome de até 40 caracteres e uma lista de 40 tipos de peça. A ordem segue a perspectiva do jogador, da esquerda para a direita e da frente para o fundo, inclusive quando ele joga como vermelho. A migração `0001_formations` é aplicada na inicialização do servidor.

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
| `setup_progress` | `matchId`, `cells` (índices y × 10 + x), `exchange` opcional (duas coordenadas ocupadas) | Substitui as casas ocupadas na sua zona e atualiza o rival, sem patentes nem IDs privados |
| `setup_shuffle` | | Sorteia seu exército de novo |
| `setup_swap` | `a`, `b` (`{x,y}`) | Troca duas fichas suas |
| `setup_ready` | | Confirma. Com os dois confirmados, a partida começa |
| `move` | `from`, `to` | Jogada (movimento ou ataque) |
| `resign` | | Desiste |
| `sync` | | Pede o `state` atual |

### Servidor → cliente

- `hello` `{user, rules:{scoutLongAttack}}`: logo após conectar.
- `queue` `{status: "waiting"|"left"}`, `room` `{code}`.
- `state` `{matchId, opponent:{id,username,connected}, view}`: snapshot completo. `view` = `{phase: "setup"|"playing"|"finished", team, turn, ply, ready:{self,opponent}, board, winner, reason}`.
  Na preparação, as fichas próprias representam a reserva inicial. O rival vê apenas as casas ocupadas, com identificadores públicos derivados da casa inicial. Ao confirmar, todas as 40 casas ficam ocupadas.
  Cada célula é `null` ou `{id, team, type?}`. `type` (1..12) só vem nas suas fichas; ao fim da
  partida vem em todas. `winner`: `blue|red|draw`; `reason`: `flag|no_moves|resign|abandon`.
- `move` `{move:{ply, team, from, to, attackerType, defenderType, outcome, message}}`: enviado aos dois antes do
  `state`. Em combate, as duas patentes aparecem aqui para o duelo; depois voltam a ficar ocultas no `state`.
  `outcome`: `move|attacker_wins|defender_wins|tie`.
- `setup_exchange` `{matchId, a, b}` informa uma troca visual entre duas casas ocupadas do rival durante a preparação. A confirmação da formação não gera esses eventos.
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

## Cliente Godot

- `core/network.gd` (autoload `Network`): login HTTP, WebSocket com reconexão automática e sessão salva em `user://combatentes.cfg`.
- `core/game_manager.gd`: modo online. O jogador local é sempre Azul e fica embaixo; quando o servidor o
  designa vermelho, as coordenadas giram 180° e os times se invertem. Eventos `move` e `state` entram numa
  fila para não interromper animações e duelos.
- `scenes/menu/menu.tscn` (cena inicial): início, login/cadastro e lobby (fila, sala com código).
- Endereço do servidor: campo "Servidor" na tela de login (padrão `http://localhost:3000`).

Testes do cliente (ajuste o caminho do Godot):

```bash
godot --headless --path . -s res://tests/test_online_sim.gd   # mensagens simuladas
godot --headless --path . -s res://tests/test_menu.gd
tests/run_online.sh   # sobe servidor (porta 3100) + bot e roda o cliente de ponta a ponta
```

## Testar no iPhone

1. `scripts/export_ios.sh` gera `build/ios/Combatentes.xcodeproj` (preset "iOS", bundle `com.pablogeokar.combatentes`,
   time `KDZ8K7U9A7`, assinatura automática). Refaça a exportação sempre que mudar o jogo.
2. Conecte o iPhone, ative o *Modo Desenvolvedor* (Ajustes > Privacidade e Segurança) e confie no Mac.
3. `open build/ios/Combatentes.xcodeproj`, escolha o iPhone como destino e rode (Cmd+R). Na primeira vez o
   Xcode registra o aparelho e cria o perfil. Depois, em Ajustes > Geral > VPN e Gerenciamento de Dispositivo,
   confie no certificado de desenvolvedor.
4. O servidor precisa ser acessível pela rede: rode `npm run dev` no Mac (escuta em `0.0.0.0`), deixe iPhone e
   Mac na mesma Wi-Fi e, no campo "Servidor" do login, use `http://<IP do Mac>:3000` (veja com `ipconfig getifaddr en0`).
   Aceite o aviso de "Rede local" no primeiro uso.

## Exportar para Web e macOS

- `scripts/export_web.sh [serve]` gera `build/web/index.html` (preset "Web", sem threads, então não exige COOP/COEP).
  Com `serve`, publica em `http://localhost:8060`. Em uma página `https://`, o navegador bloqueia `ws://`:
  hospede o servidor com TLS (`wss`) fora do ambiente local.
- `scripts/export_macos.sh` gera `build/macos/Combatentes.zip` (universal, assinatura ad-hoc). Em outro Mac, o
  Gatekeeper bloqueia o app: abra com botão direito > Abrir, ou rode `xattr -cr Combatentes.app`.
  Distribuir sem esse aviso exige certificado Developer ID e notarização.

## Deploy no Render

O `render.yaml` na raiz descreve o serviço (rootDir `server`, build `npm ci && npm run build`, start `npm start`,
health check `/health`). No Render: *New > Blueprint*, aponte para o repositório e preencha `DATABASE_URL`
(connection string do Postgres, p.ex. Neon). `JWT_SECRET` é gerado automaticamente. As migrações rodam ao iniciar.
Depois, no jogo, use `https://<seu-servico>.onrender.com` no campo "Servidor" (o cliente conecta por `wss`).
No plano free o serviço hiberna após 15 min sem tráfego e derruba as conexões; partidas em andamento são
retomadas do banco quando ele acorda.

## Endereço do servidor no cliente (DEBUG)

`core/app_config.gd` define o servidor padrão: `DEBUG=false` usa `https://combatentes.onrender.com` e
`DEBUG=true` usa `http://localhost:3000`. No editor e no desktop, a variável de ambiente tem prioridade
(`DEBUG=true godot --path .`). Em builds exportados (Web, iOS, macOS pelo Finder) não há variável de ambiente
em tempo de execução: altere a constante `DEBUG` antes de exportar. Dentro do jogo, *Configurações* mostra o
endereço, permite editá-lo (por exemplo para o IP do Mac no iPhone) e restaurar o padrão. Trocar de servidor
encerra a sessão.
