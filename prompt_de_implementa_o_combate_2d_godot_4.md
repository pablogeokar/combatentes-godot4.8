# Prompt de Implementação: Jogo de Estratégia 2D estilo "Combate" (Stratego) na Godot 4.8

Atue como um **Engenheiro de Jogos Sênior especialista em Godot 4 (GDScript)** e **Game Designer de jogos táticos por turnos**. Sua missão é implementar, passo a passo e com código limpo e modular, um jogo de tabuleiro digital **2D** inspirado no clássico **Combate (Stratego)**.

---

## 1. Visão Geral do Projeto

* **Engine:** Godot 4.8 (2D)
* **Linguagem:** GDScript (com tipagem estática sempre que possível)
* **Gênero:** Estratégia por turnos em grid, com mecânicas de blefe, memória e hierarquia militar.
* **Objetivo do Jogo:** Capturar a **Bandeira** inimiga (ou deixar o oponente sem nenhuma peça móvel).
* **Direção de Arte:** Fichas táticas ilustradas em 2D com contorno escuro (*ink outlines*), paleta militar neutra (tons oliva, cáqui, cinza-aço e pergaminho `#EAE5D9`, `#5E6444`, `#555C5E`), moldura diferenciando os dois exércitos (**Exército Azul** vs. **Exército Vermelho**).

---

## 2. Regras do Tabuleiro e Hierarquia Militar

### 2.1. O Tabuleiro (Grid 10×10)
* Dimensão: **10 colunas × 10 linhas**.
* **Dois lagos centrais intransponíveis** (blocos 2×2):
  * Lago Esquerdo: `(x: 2..3, y: 4..5)`
  * Lago Direito: `(x: 6..7, y: 4..5)`
* **Zonas de posicionamento inicial:**
  * Jogador 1 (Azul): linhas `6..9` (parte inferior).
  * Jogador 2 (Vermelho / IA): linhas `0..3` (parte superior).
* **Linhas centrais neutras:** linhas `4..5` (exceto os lagos).

### 2.2. Hierarquia e Regras Especiais de Combate

| Patente / Peça | Força (Rank) | Movimento | Regra Especial |
| :--- | :---: | :--- | :--- |
| **Marechal** | `10` | 1 casa ortogonal | Peça mais forte no combate direto. Perde se for **atacado** pelo Espião. |
| **General** | `9` | 1 casa ortogonal | — |
| **Coronel** | `8` | 1 casa ortogonal | — |
| **Major** | `7` | 1 casa ortogonal | — |
| **Capitão** | `6` | 1 casa ortogonal | — |
| **Tenente** | `5` | 1 casa ortogonal | — |
| **Sargento** | `4` | 1 casa ortogonal | — |
| **Cabo Armeiro** | `3` | 1 casa ortogonal | **Único** capaz de desarmar e vencer a **Bomba**. |
| **Soldado (Explorador)** | `2` | **Múltiplas casas** em linha reta (ortogonal) | Não pode pular sobre peças nem atravessar lagos. Pode atacar ao final do movimento (ou opcionalmente apenas mover — torne isso configurável por flag). |
| **Espião** | `1` | 1 casa ortogonal | Se **atacar** o **Marechal (10)**, vence. Se for atacado pelo Marechal, perde. |
| **Bomba** | `B` (`-1`) | **Imóvel** | Destrói qualquer atacante, **exceto** o Cabo Armeiro (3). |
| **Bandeira** | `⚑` (`0`) | **Imóvel** | Ao ser capturada, encerra imediatamente a partida com vitória do atacante. |

* **Empate de patentes iguais:** ambas as peças são destruídas e removidas do tabuleiro.
* **Blefe e Memória:** as peças do oponente aparecem **ocultas (verso da ficha)** até entrarem em combate. O jogador pode clicar com o **botão direito** em uma peça inimiga para alternar um **marcador de suspeita** (`?`, `Bomba`, `Alto`, `Baixo`).

---

### 2.3. Decisões de implementação de Combatentes

* Cada lado recebe 40 fichas. Da força 1 à 10, use respectivamente 1, 8, 5, 4, 4, 4, 3, 2, 1 e 1 fichas, mais 6 bombas e 1 bandeira.
* Distribua os dois exércitos automaticamente. Permita ao Azul sortear de novo ou trocar duas fichas antes de começar. Exija uma saída válida para cada exército. Azul começa.
* Use os identificadores 11 e 12 para os tipos Bomba e Bandeira. As forças são -1 e 0. Com scout_long_attack desligado, o Soldado ainda pode atacar a casa vizinha.
* Ao terminar o duelo, esconda novamente a patente inimiga, inclusive no diário. A bomba vencedora fica em sua casa. A suspeita acompanha a ficha até ser removida manualmente ou a ficha sair do jogo.
* A captura da bandeira tem prioridade. Sem jogadas legais, mesmo por bloqueio, o lado perde. Bloqueio simultâneo resulta em empate.
* A IA só considera patentes adversárias reveladas. Mantenha a informação oculta também no diário.

## 3. Arquitetura de Pastas e Cenas (Godot 4)

Siga estritamente a separação entre **regras puras (lógica)** e **representação visual (nós 2D)**:

```text
res://
├── core/
│   ├── game_manager.gd        # Autoload: gerencia fases (SETUP, PLAY, DUEL, GAME_OVER), turno atual e sinais globais
│   ├── piece_data.gd          # Resource customizado: id, name, rank, team, is_movable, special_type
│   └── board_logic.gd         # Classe pura (RefCounted): grid 10x10, lagos, validação de movimentos e resolução de duelos
├── scenes/
│   ├── main.tscn              # Cena principal que conecta Board2D, HUD e DuelOverlay
│   ├── board/
│   │   ├── board_2d.tscn      # Renderiza o grid 10x10, lagos, highlights de seleção e destinos válidos
│   │   └── piece_2d.tscn      # Ficha 2D em camadas (Moldura, Retrato, Badge de Patente, Verso/Fog, Marcador de Suspeita)
│   └── duel/
│       └── duel_overlay.tscn  # Popup animado 2D com Tween, flash, screen shake e partículas para resolver duelos
└── assets/
    ├── peças.png              # Atlas de 4 colunas e 3 linhas
    ├── carta.png              # Verso
    ├── tabuleiro.jpeg         # Grade e lagos
    └── batalha.jpeg           # Fundo do duelo
```

---

## 4. Requisitos Técnicos de Cada Módulo

### 4.1. `core/piece_data.gd`
* Deve estender `Resource` e usar `class_name PieceData`.
* Enums:
  * `Team { BLUE, RED }`
  * `PieceType { SPY = 1, SCOUT = 2, MINER = 3, SERGEANT = 4, LIEUTENANT = 5, CAPTAIN = 6, MAJOR = 7, COLONEL = 8, GENERAL = 9, MARSHAL = 10, BOMB = 11, FLAG = 12 }`

### 4.2. `core/board_logic.gd`
* Deve funcionar **sem depender de nós visuais** (`Node2D`), facilitando testes e futura expansão para IA ou multiplayer.
* Funções obrigatórias:
  * `is_lake(pos: Vector2i) -> bool`
  * `is_in_bounds(pos: Vector2i) -> bool`
  * `get_valid_moves(from: Vector2i) -> Array[Vector2i]`
  * `resolve_combat(attacker: PieceData, defender: PieceData) -> Dictionary` (retorna vencedor, perdedor, se houve empate, se foi captura de bandeira ou desarme de bomba).
  * `check_game_over() -> int` (verifica se a bandeira foi capturada ou se algum time ficou sem movimentos válidos).

### 4.3. `scenes/board/piece_2d.tscn`
* Monte a ficha usando nós nativos para manter nitidez:
  * `Panel` / `NinePatchRect` (**Base/Moldura**) — muda cor conforme o `Team`.
  * `TextureRect` (**Retrato**) — pronto para receber o PNG da patente.
  * `Label` (**Badge de Patente**) — número (`10..1`), `B` ou `⚑`.
  * `ColorRect` / `TextureRect` (**Verso / Fog**) — cobre retrato e número quando a peça é do oponente no tabuleiro.
  * `Label` (**Marcador de Suspeita**) — controlado pelo clique direito.
* Inclua método `flip_reveal(revealed: bool)` com animação rápida de escala no eixo X usando `Tween`.

### 4.4. `scenes/duel/duel_overlay.tscn`
* Quando um ataque ocorre, o tabuleiro é pausado e o `DuelOverlay` exibe as duas fichas frente a frente.
* Animação curta (1.5s a 2.5s):
  * Aproximação das cartas via `Tween`.
  * Impacto com *screen shake* + `CPUParticles2D` (faíscas ou explosão para Bomba).
  * Revelação clara do resultado (ex.: `"ESPIÃO EMBOSCOU O MARECHAL!"`, `"BOMBA DESARMADA!"`, `"EMPATE"`).
* Ao concluir, emite o sinal `duel_finished(result)` para o `GameManager` atualizar o tabuleiro e passar o turno.

---

## 5. Plano de Entrega Incremental

Implemente em etapas claras e testáveis, entregando o código completo de cada arquivo na ordem abaixo:

1. **Etapa 1 — Núcleo de Regras:** `piece_data.gd`, `board_logic.gd` e `game_manager.gd`.
2. **Etapa 2 — Visual do Tabuleiro e Fichas:** `piece_2d.tscn` + `piece_2d.gd` e `board_2d.tscn` + `board_2d.gd` (com *placeholders* coloridos caso os PNGs ainda não estejam carregados).
3. **Etapa 3 — Resolução de Duelos e HUD:** `duel_overlay.tscn` + `duel_overlay.gd` e `main.tscn` integrando turnos e botão de "Auto-Posicionar".
4. **Etapa 4 — IA estratégica:** Proteja a bandeira com bombas e um guarda. Ofereça três níveis antes de começar. O Fácil memoriza 2 sobreviventes, o Médio 6 e o Difícil todos. No Difícil, planeje caminhos e avalie contra-ataques. A memória acompanha a ficha e é limpa a cada partida.

Implemente e valide as quatro etapas na Godot 4.8. Registre res://core/game_manager.gd como GameManager em Projeto → Configurações do Projeto → Globais → Autoload. Configure res://scenes/main.tscn como cena principal. Execute os testes sem interface com `godot --headless --import` e `godot --headless --script res://tests/test_runner.gd`.
