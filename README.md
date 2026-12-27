# Combatentes

Jogo de estratégia por turnos inspirado no clássico *Combate* (Stratego), feito em **Godot 4.8**. Cada
jogador tem 40 peças escondidas: o adversário só descobre uma patente quando as peças se enfrentam. Vence
quem capturar a bandeira inimiga ou deixar o rival sem movimentos.

Dá para jogar contra a IA (três níveis) ou online contra outra pessoa, no desktop (macOS), no navegador e
no iPhone. O tabuleiro é 3D, numa sala de comando com luminárias, e cada combate vira um duelo animado.

![Menu principal](docs/screenshots/01-menu.jpg)

## Sumário

- [Telas](#telas)
- [Como jogar](#como-jogar)
  - [Objetivo](#objetivo)
  - [O tabuleiro](#o-tabuleiro)
  - [As peças](#as-peças)
  - [Movimento](#movimento)
  - [Combate](#combate)
  - [Fim de partida](#fim-de-partida)
- [Controles](#controles)
- [Modos de jogo](#modos-de-jogo)
- [Instalação e execução](#instalação-e-execução)
- [Servidor multiplayer](#servidor-multiplayer)
- [Testes](#testes)
- [Exportar e publicar](#exportar-e-publicar)
- [Estrutura do projeto](#estrutura-do-projeto)
- [Créditos](#créditos)

## Telas

| | |
| --- | --- |
| ![Posicionamento](docs/screenshots/04-posicionamento.jpg) **Posicionamento:** escolha uma peça na reserva e uma casa nas suas quatro fileiras. | ![Formação pronta](docs/screenshots/05-formacao-pronta.jpg) **Formação pronta:** use *Auto-posicionar* ou carregue uma formação salva. |
| ![Partida](docs/screenshots/06-partida.jpg) **Partida:** suas peças mostram a patente; as do rival aparecem encapuzadas. | ![Seleção](docs/screenshots/07-selecao.jpg) **Seleção:** a câmera se aproxima e marca os destinos possíveis. |
| ![Arrasto](docs/screenshots/08-arrasto.jpg) **Movimento:** a peça desliza pelo tabuleiro, levanta poeira e deixa marcas. | ![Duelo](docs/screenshots/09-duelo.jpg) **Duelo:** quando peças se encontram, as duas patentes são reveladas. |
| ![Resultado do duelo](docs/screenshots/10-duelo-resultado.jpg) **Resultado:** o vencedor fica na casa; o perdedor sai do jogo. | ![Vitória](docs/screenshots/11-vitoria.jpg) **Fim de partida:** vitória ou derrota, com opção de rejogar. |
| ![Login](docs/screenshots/02-login.jpg) **Acesso online:** crie uma conta ou entre para jogar pela internet. | ![Configurações](docs/screenshots/03-configuracoes.jpg) **Configurações:** endereço do servidor multiplayer. |

## Como jogar

### Objetivo

Capture a **Bandeira** do adversário. Você também vence se o adversário não tiver nenhuma peça que possa
se mover.

### O tabuleiro

- Grade de **10 × 10** casas.
- Você joga com o exército **Azul**, nas quatro fileiras de baixo. O **Vermelho** ocupa as quatro de cima.
- No centro há **dois lagos** de 2 × 2 casas. Nenhuma peça entra ou passa por eles.
- As duas fileiras do meio começam vazias: é o campo de batalha.
- O Azul começa jogando.

### As peças

Cada exército tem 40 peças. A patente maior vence a menor, com as exceções descritas na tabela.

| Patente | Peça | Qtd. | O que faz |
| :-: | --- | :-: | --- |
| 10 | Marechal | 1 | A peça mais forte. Perde para o Espião se o Espião atacar primeiro. |
| 9 | General | 1 | Supera todas as patentes abaixo de 9. |
| 8 | Coronel | 2 | Move uma casa. |
| 7 | Major | 3 | Move uma casa. |
| 6 | Capitão | 4 | Move uma casa. |
| 5 | Tenente | 4 | Move uma casa. |
| 4 | Sargento | 4 | Move uma casa. |
| 3 | Cabo Armeiro | 5 | O único que **desarma bombas**. |
| 2 | Soldado | 8 | Anda **quantas casas quiser** em linha reta e pode atacar de longe. |
| 1 | Espião | 1 | A mais fraca, mas **derrota o Marechal** quando ataca. |
| B | Bomba | 6 | Imóvel. Derrota qualquer atacante, exceto o Cabo Armeiro. |
| Bd | Bandeira | 1 | Imóvel. Se for capturada, você perde. |

### Movimento

- Na sua vez, mova **uma** peça para uma casa vizinha na horizontal ou na vertical (nunca na diagonal).
- O **Soldado** anda várias casas em linha reta, desde que o caminho esteja livre. Ele não salta peças nem
  lagos e pode atacar a primeira peça inimiga que encontrar no caminho.
- **Bomba** e **Bandeira** nunca se movem.
- Mover para uma casa ocupada por uma peça inimiga é um **ataque**.

### Combate

Ao atacar, as duas peças são reveladas num duelo:

- A **patente maior vence**. O perdedor sai do tabuleiro e, se o atacante venceu, ele ocupa a casa.
- **Patentes iguais:** as duas peças caem.
- **Espião ataca o Marechal:** o Espião vence. Se o Marechal atacar o Espião, o Marechal vence.
- **Atacar uma Bomba:** a bomba explode e o atacante cai, a menos que seja um **Cabo Armeiro**, que a desarma.
- **Atacar a Bandeira:** você a captura e vence a partida.

Depois do duelo, as patentes voltam a ficar ocultas para quem não é dono da peça. Guarde o que viu: para
ajudar, você pode **marcar suspeitas** nas peças rivais (`?`, `Bomba`, `Alto`, `Baixo`).

### Fim de partida

| Situação | Resultado |
| --- | --- |
| Bandeira inimiga capturada | Vitória de quem capturou |
| Um lado sem nenhuma peça que possa se mover | Vitória do outro lado |
| Os dois lados sem movimentos | Empate |
| Desistência (online) ou abandono por mais de 60 s | Vitória do adversário |

A tela final mostra o motivo, o turno e o nível da IA. Ela também tem os botões **Rejogar** e **Menu principal**.

### Dicas

- Proteja a Bandeira na fileira de trás, cercada de Bombas.
- Use os Soldados para explorar: eles revelam peças inimigas sem arriscar patentes altas.
- Guarde os Cabos Armeiros para abrir caminho até a Bandeira.
- Esconda o Espião perto de onde você espera encontrar o Marechal rival.

## Controles

### Posicionamento

1. Toque ou clique numa peça da reserva (a lista mostra quantas restam de cada tipo).
2. Toque ou clique numa casa das suas quatro fileiras para colocá-la.
3. Para trocar duas peças, selecione uma já colocada e depois outra. **Limpar** devolve tudo à reserva.
4. **Auto-posicionar** sorteia uma formação completa.
5. **Salvar formação** e **Carregar formação** guardam, renomeiam e excluem formações. Com login, elas
   ficam na sua conta e aparecem em qualquer dispositivo.
6. Escolha a dificuldade da IA (**Fácil**, **Médio** ou **Difícil**) e toque em **Iniciar partida**.

O jogo exige pelo menos uma peça móvel com saída livre antes de começar.

### Durante a partida

| Ação | Mouse e teclado | Toque (celular e tablet) |
| --- | --- | --- |
| Selecionar peça | Clique na peça | Toque na peça |
| Mover ou atacar | Clique no destino destacado | Toque no destino destacado |
| Marcar suspeita em peça rival | Botão direito na peça | Segure a peça |
| Girar e inclinar a câmera | Arraste com o botão esquerdo | Arraste com um dedo |
| Zoom | Roda do mouse ou pinça no trackpad | Pinça com dois dedos |
| Deslocar a visão | — | Arraste com dois dedos |
| Restaurar a câmera | Tecla `R` | Toque duas vezes na margem |
| Tela cheia | `F11` ou `Alt + Enter` (`Esc` sai) | — |

Barra superior da partida:

- **Câmera:** liga ou desliga a aproximação automática ao selecionar e acompanhar jogadas.
- **Diário:** mostra as últimas jogadas e um resumo dos controles.
- **Em janela / Tela cheia:** alterna o modo da janela.
- **Sair:** volta ao menu. Online, também há **Desistir**.

## Modos de jogo

### Contra a IA

**Menu principal → Jogar contra a IA.** A IA monta uma formação defensiva (bandeira no fundo, cercada de
bombas) e lembra das patentes que viu nos duelos. A memória depende do nível:

| Nível | Patentes que a IA lembra |
| --- | --- |
| Fácil | 2 |
| Médio | 6 |
| Difícil | 40 (todas) |

### Online

1. **Menu principal → Jogar online.**
2. Crie uma conta (**Criar conta**) ou entre (**Entrar**). O usuário tem de 3 a 20 caracteres (letras,
   números ou `_`) e a senha, no mínimo 8. A sessão fica salva no dispositivo.
3. Na **Sala de espera**:
   - **Buscar partida** entra na fila e joga contra o próximo jogador disponível.
   - **Criar sala para um amigo** gera um código. O amigo digita o código e toca em **Entrar**.
4. O tabuleiro começa vazio. Cada casa ocupada pelo adversário mostra uma Sentinela, sem revelar
   a patente. Você pode acompanhar a contagem e ver quando o adversário estiver pronto ou desconectado.
5. Posicione suas peças e confirme. A partida começa quando os dois confirmam.

O servidor valida todas as jogadas e só envia as patentes que você pode ver. Se a conexão cair, o jogo
reconecta sozinho. Quem não voltar em 60 segundos perde por abandono.

> O servidor de produção roda no plano gratuito do Render e hiberna sem uso. A primeira conexão do dia
> pode levar até um minuto.

## Instalação e execução

### Requisitos

| Ferramenta | Versão | Para quê |
| --- | --- | --- |
| [Godot](https://godotengine.org/download) | **4.8** (padrão, sem .NET) | Abrir, rodar e exportar o jogo |
| Node.js | 24 | Servidor multiplayer (opcional) |
| Docker | qualquer recente | Postgres local do servidor (opcional) |
| Xcode | recente | Só para exportar para iPhone |

O projeto usa o renderizador **Compatibility** (OpenGL/WebGL 2), então roda em máquinas modestas e no navegador.

### Rodar o jogo

```bash
git clone https://github.com/pablogeokar/combatentes-godot4.8.git
cd combatentes-godot4.8
```

- **Pelo editor:** abra o Godot, clique em *Importar*, escolha o `project.godot` e pressione `F5`.
  Na primeira abertura, o Godot importa os assets (texturas, modelos, sons). Isso leva alguns minutos.
- **Pelo terminal (macOS):**

  ```bash
  GODOT=~/Downloads/Godot.app/Contents/MacOS/Godot   # ajuste para o seu caminho
  $GODOT --path . --import      # só na primeira vez
  $GODOT --path .               # abre o jogo
  ```

O modo contra a IA funciona sem servidor. O modo online usa por padrão `https://combatentes.onrender.com`.

### Escolher o servidor (DEBUG)

`core/app_config.gd` define o servidor padrão:

| `DEBUG` | Servidor |
| --- | --- |
| `false` (padrão) | `https://combatentes.onrender.com` |
| `true` | `http://localhost:3000` |

No editor e no desktop, a variável de ambiente tem prioridade: `DEBUG=true $GODOT --path .`. Em builds
exportados (Web, iOS, macOS aberto pelo Finder) não há variável de ambiente, então altere a constante
`DEBUG` antes de exportar. Dentro do jogo, **Configurações** permite editar o endereço (por exemplo, o IP
do Mac para testar no iPhone) e restaurar o padrão. Trocar de servidor encerra a sessão.

## Servidor multiplayer

O servidor fica em [`server/`](server/): Fastify 5, WebSocket, Postgres e Drizzle ORM. Ele é autoritativo,
ou seja, guarda o estado completo e valida cada jogada com as mesmas regras do cliente.

```bash
cd server
docker compose up -d        # Postgres em localhost:5432 (banco combatentes-local)
cp .env.example .env        # troque JWT_SECRET por um segredo longo
npm install
npm run dev                 # aplica as migrações e sobe em http://localhost:3000
```

Depois, rode o jogo com `DEBUG=true` (ou aponte **Configurações** para `http://localhost:3000`).

Variáveis do `.env`:

| Variável | Padrão | Descrição |
| --- | --- | --- |
| `PORT` / `HOST` | `3000` / `0.0.0.0` | Endereço do servidor |
| `DATABASE_URL` | Postgres local | Connection string do banco |
| `JWT_SECRET` | — | Segredo dos tokens (32+ caracteres) |
| `RECONNECT_TIMEOUT_S` | `60` | Segundos para voltar antes de perder por abandono |
| `SCOUT_LONG_ATTACK` | `true` | Soldado pode atacar de longe |

As rotas HTTP, o protocolo WebSocket, a reconexão e o deploy estão documentados em
[`server/README.md`](server/README.md).

## Testes

Os testes do jogo rodam sem janela:

```bash
$GODOT --headless --path . -s res://tests/test_runner.gd     # regras, IA, partida completa
$GODOT --headless --path . -s res://tests/test_setup.gd      # posicionamento
$GODOT --headless --path . -s res://tests/test_duel.gd       # duelos
$GODOT --headless --path . -s res://tests/test_camera.gd     # câmera e zoom
$GODOT --headless --path . -s res://tests/test_mobile.gd     # interface de toque
$GODOT --headless --path . -s res://tests/test_menu.gd       # menu, login, configurações
$GODOT --headless --path . -s res://tests/test_online_sim.gd # modo online com mensagens simuladas
$GODOT --headless --path . -s res://tests/test_audio.gd      # sons e música
```

Testes que precisam do servidor local rodando:

```bash
$GODOT --headless --path . -s res://tests/test_formations.gd  # formações salvas na conta
tests/run_online.sh   # sobe servidor (porta 3100) + bot e joga de ponta a ponta
```

> `tests/run_online.sh` cria contas e partidas no banco definido em `server/.env`. Use um Postgres local,
> nunca o banco de produção.

Testes do servidor: `cd server && npm test`.

## Exportar e publicar

Os presets ficam em `export_presets.cfg`. Instale os *export templates* do Godot 4.8 antes
(*Editor → Gerenciar modelos de exportação*). Os scripts aceitam a variável `GODOT` com o caminho do executável.

### Web

```bash
scripts/export_web.sh          # gera build/web/index.html
scripts/export_web.sh serve    # gera e publica em http://localhost:8060
```

O build é feito sem threads, então não exige cabeçalhos COOP/COEP. Para publicar na **Vercel**, copie
`build/web/*` para a pasta `web/` do repositório, que é a pasta publicada. Numa página `https://`, o
servidor precisa usar TLS (`wss`).

### macOS

```bash
scripts/export_macos.sh        # gera build/macos/Combatentes.zip (universal, assinatura ad-hoc)
```

Em outro Mac, o Gatekeeper bloqueia o app: abra com botão direito → *Abrir* ou rode
`xattr -cr Combatentes.app`. Distribuir sem esse aviso exige certificado Developer ID e notarização.

### iPhone (iOS)

```bash
scripts/export_ios.sh          # gera build/ios/Combatentes.xcodeproj
open build/ios/Combatentes.xcodeproj
```

1. No preset iOS, ajuste o *bundle identifier* e o *team* da sua conta Apple.
2. Conecte o iPhone, ative o *Modo Desenvolvedor* e rode pelo Xcode (`Cmd + R`).
3. Em *Ajustes → Geral → VPN e Gerenciamento de Dispositivo*, confie no certificado.

Para testar com servidor local, deixe iPhone e Mac na mesma Wi-Fi. Em **Configurações**, use
`http://<IP do Mac>:3000` (veja o IP com `ipconfig getifaddr en0`).

### Servidor no Render

O `render.yaml` descreve o serviço. No Render, crie um *Blueprint* apontando para o repositório e preencha
`DATABASE_URL` com a connection string do Postgres (por exemplo, Neon). O `JWT_SECRET` é gerado
automaticamente e as migrações rodam ao iniciar. Detalhes em [`server/README.md`](server/README.md#deploy-no-render).

## Estrutura do projeto

```
combatentes/
├── core/                    # Lógica sem interface (autoloads e regras)
│   ├── board_logic.gd       # Tabuleiro, movimentos, combate e fim de jogo
│   ├── piece_data.gd        # Tipos, patentes e quantidades das peças
│   ├── game_manager.gd      # Estado da partida (fases, turnos, modo online) — autoload
│   ├── opponent_ai.gd       # IA com três níveis e memória de duelos
│   ├── formation_store.gd   # Formações salvas no dispositivo
│   ├── network.gd           # Login HTTP e WebSocket com reconexão — autoload
│   ├── app_config.gd        # Servidor padrão e flag DEBUG
│   └── web_text_input.gd    # Teclado virtual no navegador do celular — autoload
├── scenes/
│   ├── menu/                # Menu, login, configurações e sala de espera (cena inicial)
│   ├── main.tscn            # Tela da partida (tabuleiro + painel)
│   ├── board/               # Tabuleiro 3D, câmera, sala de comando, efeitos e shaders
│   ├── duel/                # Duelo animado entre as peças
│   ├── reserve.gd           # Painel de posicionamento
│   ├── match_bar.gd         # Barra superior da partida
│   ├── mobile_hud.gd        # Interface para telas de toque
│   └── end_screen.tscn      # Vitória, derrota e empate
├── assets/                  # Arte, modelos 3D, sons e texturas
├── tests/                   # Testes headless do Godot
├── scripts/                 # Exportação Web, macOS e iOS
├── server/                  # Servidor multiplayer (Node.js)
├── web/                     # Build Web publicado na Vercel
├── docs/screenshots/        # Imagens deste README
└── render.yaml              # Deploy do servidor no Render
```

## Créditos

- Texturas de grama e areia: [ambientCG](https://ambientcg.com) e [Poly Haven](https://polyhaven.com),
  licença CC0. Detalhes em [`assets/textures/terrain/CREDITS.md`](assets/textures/terrain/CREDITS.md).
- Feito com [Godot Engine](https://godotengine.org).
