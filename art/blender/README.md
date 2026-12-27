# Projetos do Blender

Os arquivos `.blend` desta pasta são editáveis. O jogo usa os modelos exportados em `assets/`. Mantenha os arquivos `.gdignore` para que o Godot não importe os projetos e as prévias.

Os scripts de apoio ficam em `scripts/previews/`. Execute os scripts Python no Blender com o projeto correspondente aberto nesta pasta. Os scripts de animação usam a cena ativa e os nomes dos objetos salvos.

Para atualizar as poses de vitória, execute na raiz do repositório

```sh
godot --headless --path . -s scripts/previews/vitorias/sample.gd
```

Abra `Vitorias.blend` e execute `scripts/previews/vitorias/animate.py` no Blender. Para ataques e defesas, use as respectivas pastas. Para o tabuleiro, execute `tabuleiro/dump.gd` antes de `tabuleiro/live.py`.

Os scripts Godot criam as pastas de saída em `build/previews/`. Essa pasta é temporária e ignorada pelo Git. Guarde os projetos editáveis aqui e os vídeos de revisão fora do repositório.
