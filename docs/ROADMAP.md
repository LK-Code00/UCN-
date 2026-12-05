# ROADMAP.md - Plano de Port Modular do UCN Plus para Android

## Visão Geral

| Fase | Duração Estimada | Foco Principal |
|------|------------------|----------------|
| **Fase 0** | 1-2 semanas | Extração e catalogação de assets, setup do projeto Godot |
| **Fase 1** | 2-3 semanas | Core systems: Loop, Input, Render, Audio, Save/Load |
| **Fase 2** | 3-4 semanas | Gameplay: Office systems, Câmeras, Energia, Portas, Dutos |
| **Fase 3** | 4-5 semanas | IA dos Animatrônicos (coração do jogo) |
| **Fase 4** | 2-3 semanas | Meta-jogo: Menus, Seleção, Loja, Conquistas, Finais |
| **Fase 5** | 2-3 semanas | Polish, Otimização, Testes, Build Release |
| **TOTAL** | **14-20 semanas** | **~4-5 meses** |

---

## Fase 0: Fundação e Extração (Semanas 1-2)

### 0.1 Extrator do .dat Clickteam
- [ ] **T0.1.1** Desenvolver parser completo do formato PAMU
  - Ler header, TOC (295 entradas), iterar todos os streams zlib
  - Output: JSON manifest com offset, tamanho, tipo, nome de cada asset
- [ ] **T0.1.2** Extrair e catalogar todos os assets
  - Sprites → PNG (organizados por personagem/sistema)
  - Áudio → OGG Vorbis (música) / WAV (SFX curtos)
  - Fontes → TTF
  - Dados binários → JSON/CSV (tabelas de IA, mapas, balanceamento)
- [ ] **T0.1.3** Criar atlas de texturas (TexturePacker/Godot built-in)
  - Agrupar por cena/sistema para minimizar texture binds
  - Target: <2048x2048 por atlas, compressão ETC2/ASTC
- [ ] **T0.1.4** Documentar estruturas de dados descobertas
  - Formato de animação (frames, delays, loops)
  - Formato de mapa de câmera (grid, hotspots, links)
  - Tabelas de balanceamento por personagem (velocidade, agressividade, AI params)

**Critério de Aceitação**: 100% dos assets extraídos, catalogados em `assets/manifest.json`, atlases gerados, dados de balanceamento em JSON legível.

### 0.2 Setup Projeto Godot
- [ ] **T0.2.1** Criar projeto Godot 4.3 com estrutura definida em STACK_DECISION.md
- [ ] **T0.2.2** Configurar export_presets.cfg para Android (ARM64, minSdk 24, landscape)
- [ ] **T0.2.3** Configurar .gitignore (ignorar assets/ importados, build/, .godot/)
- [ ] **T0.2.4** Setup CI/CD básico (GitHub Actions: build APK debug a cada push)
- [ ] **T0.2.5** Importar assets extraídos para o projeto Godot

**Critério de Aceitação**: Projeto Godot abre, builda APK debug vazio que roda no Android.

---

## Fase 1: Core Systems (Semanas 3-5)

### 1.1 GameManager (Autoload) - Estado Global
- [ ] **T1.1.1** Variáveis globais persistentes (noite atual, dificuldades, coins, unlocks)
- [ ] **T1.1.2** Gerenciamento de estado de jogo (MENU, CHARACTER_SELECT, PLAYING, PAUSED, GAME_OVER, SHOP, ENDING)
- [ ] **T1.1.3** Transições de cena com loading assíncrono
- [ ] **T1.1.4** Seed RNG global (replicar PRNG do Fusion)

**Critério de Aceitação**: Mudança de estado funcionalmente idêntica ao original, save/load de progresso funciona.

### 1.2 InputManager (Autoload) - Mapeamento PC → Android
- [ ] **T1.2.1** Mapeamento Teclado → Ações Godot (InputMap)
  - Setas/WASD → Navegação menus / Movimento câmera
  - Espaço/Enter → Confirmar / Fechar portas
  - Shift/Ctrl → Lanternas / Audio Lure
  - 1-9 → Seleção rápida câmeras
  - Mouse → Hover/Click botões UI
- [ ] **T1.2.2** Virtual Buttons Touch (configurável)
  - Layout: Esquerda (Porta Esq, Duto Esq, Lantern Esq) | Centro (Monitor, Energia, Audio Lure) | Direita (Porta Dir, Duto Dir, Lantern Dir)
  - Opções: Tamanho, transparência, posição, haptic feedback
- [ ] **T1.2.3** Gamepad Support (SDL GameController mapping)
  - D-Pad/Left Stick → Navegação
  - A/B/X/Y → Ações principais
  - LB/RB → Lanternas
  - LT/RT → Portas
  - Start → Pausa/Menu
- [ ] **T1.2.4** Sistema de "Input Buffer" para taps rápidos (anti-ghosting touch)

**Critério de Aceitação**: Todos os controles do PC mapeados, jogável 100% touch e gamepad, sem latência perceptível.

### 1.3 AudioManager (Autoload) - Sistema de Áudio
- [ ] **T1.3.1** Bus de áudio: Master, Music, SFX, Voice, Jumpscare (volumes independentes)
- [ ] **T1.3.2** Music Player: Crossfade, loop points, transição tensa/calma
- [ ] **T1.3.3** SFX Pool: Object pooling para AudioStreamPlayer2D (evitar alocação)
- [ ] **T1.3.4** Positional Audio: Para sons 3D (passos, ventilação, portas)
- [ ] **T1.3.5** Jumpscare Audio: Ducking automático de música, volume máximo garantido
- [ ] **T1.3.6** Carregamento streaming para músicas longas (>2 min)

**Critério de Aceitação**: Áudio idêntico ao PC (timing, volume, mixagem), sem cracks/pops, latência <50ms.

### 1.4 SaveSystem (Autoload) - Persistência
- [ ] **T1.4.1** ConfigFile-based save (compatível com estrutura kcini.mfx)
- [ ] **T1.4.2** Slots de save (múltiplos perfis)
- [ ] **T1.4.3** Auto-save em marcos (fim de noite, compra loja, conquista)
- [ ] **T1.4.4** Migração de save entre versões (versionamento)
- [ ] **T1.4.5** Backup/corrupção recovery

**Critério de Aceitação**: Save/load idêntico comportamento PC, survives app kill/reinstall (backup cloud opcional).

### 1.5 AssetManager (Autoload) - Streaming de Assets Pesados
- [ ] **T1.5.1** ResourceLoader threadado para assets grandes
- [ ] **T1.5.2** Cache LRU em `user://cache/` (limite configurável, ex: 200 MB)
- [ ] **T1.5.3** Preload crítico (assets da noite atual) + lazy load (outros)
- [ ] **T1.5.4** Progress bar durante loading inicial

**Critério de Aceitação**: APK < 100 MB, assets restantes streamed, loading < 10s em mid-range.

---

## Fase 2: Gameplay - Office Systems (Semanas 6-9)

### 2.1 Office Scene Base
- [ ] **T2.1.1** Cena `office.tscn` com layout idêntico ao original
  - Background estático (escritório)
  - CanvasLayer para HUD fixo
  - Áreas clicáveis (portas, dutos, monitor, botões)
- [ ] **T2.1.2** HUD: Energia (%), Hora (12 AM - 6 AM), Noite, Dificuldade ativa
- [ ] **T2.1.3** Transição noite → dia (6 AM = vitória)

**Critério de Aceitação**: Visual pixel-perfect com original, HUD funcional.

### 2.2 Power System (Gerenciamento de Energia)
- [ ] **T2.2.1** Bateria: Capacidade base, drain passivo por segundo
- [ ] **T2.2.2** Consumo por ação:
  - Portas fechadas: X%/seg cada
  - Luzes duto: Y%/seg cada
  - Monitor câmeras: Z%/seg
  - Ventilação: W%/seg (se aplicável)
  - Audio Lure: V%/uso
- [ ] **T2.2.3** Power Outage: Tela preta, música para, animação "power out", espera jumpscare
- [ ] **T2.2.4** Visual: Medidor pulsante quando crítico (<10%)

**Critério de Aceitação**: Fórmulas de drain idênticas ao original (validar com gameplay PC side-by-side).

### 2.3 Door System (Portas Esquerda/Direita)
- [ ] **T2.3.1** Botão fechar/abrir (toggle), estado visual (sprite porta fechada/aberta)
- [ ] **T2.3.2** Som de porta (fechar/abrir), consumo energia enquanto fechada
- [ ] **T2.3.3** Bloqueio de animatrônicos: Se porta fechada na hora certa, previne jumpscare
- [ ] **T2.3.4** Feedback visual: Luz indicadora (vermelha=fechada, verde=aberta)

**Critério de Aceitação**: Timing de porta idêntico ao PC, animação e som sincronizados.

### 2.4 Duct/Light System (Dutos e Lanternas)
- [ ] **T2.4.1** Duto Esquerdo/Direito: Botão lanterna (momentâneo/toggle)
- [ ] **T2.4.2** Verificação de animatrônico no duto (som de passos, visual na luz)
- [ ] **T2.4.3** Consumo de energia por uso da lanterna
- [ ] **T2.4.4** Animação de luz no duto (cone de luz, particulas de poeira)

**Critério de Aceitação**: Mecânica de "checar duto" idêntica, timing de passos correto.

### 2.5 Ventilation System (Ventilação - se no Plus)
- [ ] **T2.5.1** Temperatura/CO2 sobe com tempo
- [ ] **T2.5.2** Botão ventilar (consome energia, abaixa temp)
- [ ] **T2.5.3** Efeito visual: Tela embaçada, visão turva quando crítico
- [ ] **T2.5.4** Falha → Desmaio → Game Over (ou jumpscare específico)

**Critério de Aceitação**: Se mecânica existe no Plus, réplica fiel. Se não, N/A.

### 2.6 Camera System (Monitor de Câmeras)
- [ ] **T2.6.1** Cena `camera_map.tscn` separada (abre sobre office)
- [ ] **T2.6.2** Múltiplos mapas (CAM 1-10+, mapas extras do Plus)
- [ ] **T2.6.3** Navegação: Botões anterior/próximo, teclas 1-9, touch swipe
- [ ] **T2.6.4** Visual por câmera: Background estático + animatrônicos animados
- [ ] **T2.6.5** Audio Lure: Botão toca som em câmera selecionada (atrai animatrônicos)
- [ ] **T2.6.6** Consumo energia enquanto monitor aberto
- [ ] **T2.6.7** Overlay: Ruído estático (scanlines), interferência quando animatrônico perto

**Critério de Aceitação**: Todos os mapas do Plus presentes, navegação fluida, audio lure funcional.

### 2.7 Jumpscare Manager
- [ ] **T2.7.1** Sistema genérico de jumpscare: Tela cheia, animação, som, freeze frame
- [ ] **T2.7.2** Por personagem: Animação única, som único, duração única
- [ ] **T2.7.3** Transição → Game Over screen (com opção Retry/Menu)
- [ ] **T2.7.4** "Fake" jumpscares (se existirem no Plus)

**Critério de Aceitação**: Cada jumpscare frame-perfect com original, timing de som exato.

---

## Fase 3: IA dos Animatrônicos (Semanas 10-14) - **CORE CRÍTICO**

### 3.1 Arquitetura Base
- [ ] **T3.1.1** `AnimatronicBase` class (extends CharacterBody2D ou Node2D)
  - Propriedades: ID, nome, dificuldade (0-20), posição atual (câmara/escritório/duto)
  - Estados: IDLE, MOVING, AT_DOOR, AT_DUCT, JUMPSCARING, DEACTIVATED
  - Timer de decisão (thinking timer), RNG próprio (seed por instância)
  - Métodos virtuais: `decide_action()`, `move_to()`, `attack()`, `on_power_out()`
- [ ] **T3.1.2** `AnimatronicManager` (Autoload) - Spawna, atualiza, coordena todos
  - Lista ativa por noite (baseada em seleção de personagem)
  - Ordem de atualização fixa (determinística)
  - Comunicação com OfficeSystems (portas, dutos, câmeras)

### 3.2 Implementação Por Personagem (UCN Base + Plus Exclusivos)

> **NOTA**: Lista baseada no UCN original + conhecidos exclusivos do Plus. Validar com assets extraídos.

#### Personagens Base (UCN Original - 50+)
- [ ] **T3.2.01** Freddy Fazbear
- [ ] **T3.2.02** Bonnie
- [ ] **T3.2.03** Chica
- [ ] **T3.2.04** Foxy
- [ ] **T3.2.05** Golden Freddy
- [ ] **T3.2.06** Toy Freddy
- [ ] **T3.2.07** Toy Bonnie
- [ ] **T3.2.08** Toy Chica
- [ ] **T3.2.09** Mangle
- [ ] **T3.2.10** Balloon Boy
- [ ] **T3.2.11** Puppet (Marionette)
- [ ] **T3.2.12** Withered Freddy
- [ ] **T3.2.13** Withered Bonnie
- [ ] **T3.2.14** Withered Chica
- [ ] **T3.2.15** Withered Foxy
- [ ] **T3.2.16** Springtrap
- [ ] **T3.2.17** Phantom Freddy
- [ ] **T3.2.18** Phantom Bonnie
- [ ] **T3.2.19** Phantom Chica
- [ ] **T3.2.20** Phantom Foxy
- [ ] **T3.2.21** Phantom Mangle
- [ ] **T3.2.22** Phantom Puppet
- [ ] **T3.2.23** Nightmare Freddy
- [ ] **T3.2.24** Nightmare Bonnie
- [ ] **T3.2.25** Nightmare Chica
- [ ] **T3.2.26** Nightmare Foxy
- [ ] **T3.2.27** Nightmarionne
- [ ] **T3.2.28** Nightmare BB
- [ ] **T3.2.29** Plushtrap
- [ ] **T3.2.30** Circus Baby
- [ ] **T3.2.31** Ballora
- [ ] **T3.2.32** Funtime Freddy
- [ ] **T3.2.33** Funtime Foxy
- [ ] **T3.2.34** Minireena
- [ ] **T3.2.35** Bidybab
- [ ] **T3.2.36** Electrobab
- [ ] **T3.2.37** Yenndo
- [ ] **T3.2.38** Lolbit
- [ ] **T3.2.39** Happy Frog
- [ ] **T3.2.40** Mr. Hippo
- [ ] **T3.2.41** Pigpatch
- [ ] **T3.2.42** Nedd Bear
- [ ] **T3.2.43** Orville Elephant
- [ ] **T3.2.44** Helpy
- [ ] **T3.2.45** El Chip
- [ ] **T3.2.46** Deedee (shadow)
- [ ] **T3.2.47** Old Man Consequences
- [ ] **T3.2.48** Shadow Freddy
- [ ] **T3.2.49** RWQFSFASXC (Shadow Bonnie)
- [ ] **T3.2.50** XOR (glitch)

#### Personagens Exclusivos UCN Plus (A Validar)
- [ ] **T3.2.51+** [Lista a completar após extração de assets]

### 3.3 Lógica de IA Específica (Por Personagem)
Para CADA personagem, implementar:
- [ ] **Padrão de movimento** (câmeras visitadas, ordem, tempo em cada)
- [ ] **Condição de ataque** (porta, duto, monitor, aleatório)
- [ ] **Timing base** (tempo mínimo entre movimentos)
- [ ] **Escalabilidade por dificuldade** (0-20: freqência, velocidade, agressividade)
- [ ] **Interações especiais** (ex: Puppet = music box, Foxy = correr, etc.)
- [ ] **Counters** (Death Coin, Faz-Coin, Audio Lure, Heater)

**Critério de Aceitação Geral**: Side-by-side com PC - mesmo personagem, mesma dificuldade, mesmo comportamento observável (timing de ataque, câmeras visitadas, taxa de sucesso de defesa).

### 3.4 Sistemas Especiais de IA
- [ ] **T3.4.1** Deedee / Shadow mechanics (aparecem aleatoriamente, adicionam personagem)
- [ ] **T3.4.2** Old Man Consequences (minigame/final alternativo)
- [ ] **T3.4.3** Power Out behavior (cada personagem reage diferente)
- [ ] **T3.4.4** 6 AM behavior (parar, jumpscare final se falhar)
- [ ] **T3.4.5** Custom Night presets (desafios pré-definidos)

---

## Fase 4: Meta-Jogo (Semanas 15-17)

### 4.1 Main Menu
- [ ] **T4.1.1** Cena `main_menu.tscn` - Background animado, logo, música tema
- [ ] **T4.1.2** Botões: New Game, Continue, Custom Night, Shop, Achievements, Options, Quit
- [ ] **T4.1.3** Animações de entrada/saída, navegação gamepad/touch

### 4.2 Character Select / Custom Night
- [ ] **T4.2.1** Grid de todos os personagens (scrollável)
- [ ] **T4.2.2** Slider dificuldade 0-20 por personagem (click/drag touch)
- [ ] **T4.2.3** Presets (botões: "Golden Freddy", "10/20 Mode", "All 20", "Random")
- [ ] **T4.2.4** Randomizador com seed exibível
- [ ] **T4.2.5** Preview de personagem (animação idle, jumpscare preview)
- [ ] **T4.2.6** Validação: Pelo menos 1 personagem > 0 para iniciar

### 4.3 Shop (Loja de Skins/Extras)
- [ ] **T4.3.1** Moeda: Faz-Coins (ganhos por noite completada, dificuldade)
- [ ] **T4.3.2** Categorias: Office Skins, Character Skins, Cutscenes, Music, Extras
- [ ] **T4.3.3** Sistema de compra/desbloqueio persistente
- [ ] **T4.3.4** Preview de skin (aplicada no menu/office)

### 4.4 Achievements (Conquistas)
- [ ] **T4.4.1** Lista completa (sobreviver noites, desafios, secrets, easter eggs)
- [ ] **T4.4.2** Ícones, descrições, progresso oculto/revelado
- [ ] **T4.4.3** Recompensas (Faz-Coins, unlocks)

### 4.5 Endings (Múltiplos Finais)
- [ ] **T4.5.1** Final Normal (6 AM noite 5/7)
- [ ] **T4.5.2** Final "Golden Freddy" / Secret
- [ ] **T4.5.3** Final "Old Man Consequences"
- [ ] **T4.5.4** Finais extras do Plus (validar com assets)
- [ ] **T4.5.2** Cutscenes/imagens estáticas com música, texto
- [ ] **T4.5.3** Galeria de finais desbloqueados no menu

### 4.6 Options / Settings
- [ ] **T4.6.1** Gráficos: Qualidade (Baixa/Média/Alta), VSync, FPS Cap (30/60/Uncapped), Scanlines/CRT shader toggle
- [ ] **T4.6.2** Áudio: Volumes (Master, Música, SFX, Voz, Jumpscare), Mute toggle
- [ ] **T4.6.3** Controles: Layout virtual buttons (presets + custom), gamepad mapping, sensibilidade
- [ ] **T4.6.4** Gameplay: Dificuldade padrão, auto-pause on focus loss, confirm quit
- [ ] **T4.6.5** Acessibilidade: Reduzir jumpscare intensity (opcional), colorblind modes
- [ ] **T4.6.6** Idiomas: Português, Inglês (outros se no original)

---

## Fase 5: Polish, Otimização, Testes, Release (Semanas 18-20)

### 5.1 Otimização Mobile
- [ ] **T5.1.1** Texture Atlases: Verificar todos < 2048x2048, compressão ETC2/ASTC
- [ ] **T5.1.2** Sprite Batching: Mesma textura = mesmo draw call (Godot auto-batch)
- [ ] **T5.1.3** Object Pooling: Jumpscares, SFX, partículas, UI popups
- [ ] **T5.1.4** Redução alocação/frame: Reusar arrays, dicionários, evitar `new()` em `_process`
- [ ] **T5.1.5** Threading: Audio loading, asset streaming, save/load em background
- [ ] **T5.1.6** Quality Presets: Low (30 FPS, sem shaders, textures 50%), Medium, High
- [ ] **T5.1.7** Profiling: Android Studio Profiler / Perfetto - target < 16ms/frame (60 FPS)

### 5.2 Testes de Paridade Funcional (Checklist Final)

#### Personagens e Mecânicas
- [ ] Todos os personagens do UCN Plus presentes e funcionais
- [ ] Todas as mecânicas novas/alteradas do Plus vs UCN original
- [ ] Balanceamento idêntico (dificuldade 0-20 comporta igual)

#### Mapas e Layout
- [ ] Todos os mapas de câmera (CAM 1-N + extras Plus)
- [ ] Layout do escritório pixel-perfect
- [ ] Transições office ↔ camera map suaves

#### Sistemas Core
- [ ] Energia: Drain passivo + por ação = valores originais
- [ ] Portas: Timing, som, bloqueio = original
- [ ] Dutos/Lanternas: Check timing, passos, consumo = original
- [ ] Ventilação: Se no Plus, fiel; senão N/A
- [ ] Monitor: Navegação, audio lure, estática, consumo = original

#### Meta-Jogo
- [ ] Loja: Todos itens, preços, unlocks = original
- [ ] Conquistas: Todas, condições, recompensas = original
- [ ] Finais: Todos desbloqueáveis, condições = original
- [ ] Save/Load: Mesmos slots, mesmos dados, migração OK

#### Áudio e Visual
- [ ] Toda música (ambiente, tensão, jumpscare, menus)
- [ ] Todos SFX (portas, passos, buzzer, rádio, ventilação)
- [ ] Todos jumpscares (animação, som, duração, tela game over)
- [ ] UI: Menus, HUD, seleção, loja = visual original

#### Configurações
- [ ] Gráficos, áudio, controles, gameplay, acessibilidade salvam e aplicam

### 5.3 Testes em Dispositivos
| Dispositivo | Target | Testes |
|-------------|--------|--------|
| **High-end** (Snapdragon 8 Gen 3, etc) | 60 FPS estável | Stress test: 20/20 mode, todos personagens |
| **Mid-range** (Snapdragon 7 Gen 1, Dimensity 1080) | 60 FPS estável | Gameplay normal, todas noites |
| **Low-end** (Snapdragon 680, Helio G99) | 30 FPS mínimo | Quality Low, gameplay básico |
| **Tablet** | 60 FPS, layout adaptado | Touch areas, orientação |
| **Emulador** (x86_64) | Funcional | CI/CD, testes automatizados |

### 5.4 Build Release
- [ ] **T5.4.1** Assinatura de release (keystore seguro, backup)
- [ ] **T5.4.2** Build AAB (Google Play) + APK (sideload)
- [ ] **T5.4.3** Verificação: Tamanho APK/AAB, arquiteturas, minSdk/targetSdk
- [ ] **T5.4.4** Testes finais em dispositivo físico (instalação, primeira execução, gameplay 30 min)
- [ ] **T5.4.5** Geração de screenshots/promo para store (se aplicável)

### 5.5 Documentação Final
- [ ] **T5.5.1** `OPTIMIZATION.md` - Detalhes de otimizações aplicadas, ganhos medidos
- [ ] **T5.5.2** `TESTING.md` - Relatório de testes, bugs conhecidos, dispositivos testados
- [ ] **T5.5.3** `README.md` - Instruções de build, dependências, como contribuir
- [ ] **T5.5.4** `PARITY_REPORT.md` - Relatório final de paridade funcional vs PC

---

## 6. Rastreamento de Progresso

### Milestones Entregáveis

| Milestone | Entregável | Data Alvo |
|-----------|------------|-----------|
| M0 | `assets/manifest.json`, projeto Godot buildando | Semana 2 |
| M1 | Core systems funcionais (Input, Audio, Save, GameManager) | Semana 5 |
| M2 | Office jogável (portas, dutos, câmeras, energia, power out) | Semana 9 |
| M3 | **MVP**: 1 noite completável com 5+ animatrônicos | Semana 12 |
| M4 | Todos personagens + IA implementada | Semana 16 |
| M5 | Meta-jogo completo (menus, loja, conquistas, finais) | Semana 18 |
| M6 | **Release Candidate**: Build assinado, testado, otimizado | Semana 20 |

### Riscos de Cronograma

| Risco | Mitigação |
|-------|-----------|
| Extração .dat mais lenta que previsto | Priorizar assets core (office, chars principais), lazy-load resto |
| IA de personagem complexa não documentada | Implementar base genérica, refinar por observação side-by-side |
| Performance low-end não atinge 30 FPS | Quality presets agressivos, reduzir resolução render alvo |
| Assets > 2 GB após extração | Streaming obrigatório, APK < 100 MB, resto em `user://` |

---

## 7. Definição de "Pronto" (Definition of Done)

Um módulo está **DONE** quando:
1. ✅ Código implementado, comentado (mapeamento Clickteam → Godot)
2. ✅ Testes unitários básicos (se aplicável)
3. ✅ Testado manualmente no PC (Godot editor) e Android (device/emulador)
4. ✅ Paridade comportamental validada vs PC (side-by-side ou vídeo comparativo)
5. ✅ Sem erros no logcat (Release build)
6. ✅ Performance dentro do target (60 FPS mid, 30 FPS low)
7. ✅ Documentado no respectivo .md (ROADMAP, OPTIMIZATION, TESTING)

---

*Documento vivo - atualizado conforme progresso*
*Versão inicial: 2026-12-05*