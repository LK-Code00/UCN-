# STACK_DECISION.md - Decisão de Engine/Framework para Port Android

## 1. Critérios de Avaliação

| Critério | Peso | Descrição |
|----------|------|-----------|
| **Fidelidade à Lógica Clickteam** | 30% | Facilidade de mapear eventos/frames do Fusion para código |
| **Performance 2D Mobile** | 25% | 60 FPS estável em mid-range, 30 FPS em low-end |
| **Tamanho do APK** | 15% | Mínimo overhead de runtime |
| **Suporte a Input Touch/Gamepad** | 10% | Mapeamento natural de controles PC → Mobile |
| **Pipeline de Assets** | 10% | Importação fácil de sprites, áudio, atlases |
| **Curva de Aprendizado/Produtividade** | 5% | Velocidade de desenvolvimento |
| **Comunidade/Ecossistema** | 5% | Disponibilidade de plugins, documentação |

---

## 2. Candidatas Avaliadas

### 2.1 Godot 4 (GDScript) ✅ **ESCOLHIDA**

| Aspecto | Avaliação |
|---------|-----------|
| **Fidelidade Clickteam** | ⭐⭐⭐⭐⭐ Sistema de nodes/scenes mapeia naturalmente frames/objetos do Fusion. Sinais (signals) = eventos. Variáveis globais = Autoloads. |
| **Performance 2D** | ⭐⭐⭐⭐⭐ Renderizador 2D dedicado, batching automático, atlas de texturas nativo. 60 FPS fácil em mid-range. |
| **Tamanho APK** | ⭐⭐⭐⭐ ~25-35 MB base (template release), otimizável para <20 MB. |
| **Input Touch/Gamepad** | ⭐⭐⭐⭐⭐ InputEvent system completo. TouchScreenButton, VirtualJoystick, mapeamento gamepad nativo. |
| **Pipeline Assets** | ⭐⭐⭐⭐⭐ Importa PNG, OGG, WAV, TTF nativamente. TexturePacker integrado. Atlas automático. |
| **Produtividade** | ⭐⭐⭐⭐⭐ GDScript sintaxe similar a Python. Hot reload. Editor visual. |
| **Comunidade** | ⭐⭐⭐⭐⭐ Crescendo rápido. Godot 4 estável desde 2023. |

**Vantagens Específicas para UCN Plus:**
- **Scene System** = Frames do Fusion. Cada frame (Menu, Office, Camera Map, Shop) = Scene separada.
- **Autoload (Singletons)** = Variáveis Globais do Fusion (GameManager, AudioManager, SaveSystem).
- **AnimationPlayer** = Sistema de animações do Fusion (spritesheets, frames, loops).
- **TileMap** = Mapas de câmera/escritório baseados em grid.
- **AudioStreamPlayer** = Canais de áudio múltiplos (música, SFX, voz) com bus de mixagem.
- **ResourceLoader** = Carregamento assíncrono de assets pesados (1.6 GB → streaming).
- **Export Templates** = Build Android one-click (APK/AAB), suporte a ARM64/ARMv7/x86_64.

### 2.2 Unity (C#) ❌

| Aspecto | Avaliação |
|---------|-----------|
| **Fidelidade Clickteam** | ⭐⭐⭐ GameObjects/Components ≠ Frames/Eventos. Requer mais boilerplate. |
| **Performance 2D** | ⭐⭐⭐ URP 2D bom, mas overhead do runtime Mono/IL2CPP. |
| **Tamanho APK** | ⭐⭐ ~20-30 MB mínimo (com stripping), mas costuma passar de 50 MB. |
| **Input** | ⭐⭐⭐ Novo Input System complexo; legacy deprecated. |
| **Pipeline Assets** | ⭐⭐⭐⭐ Excelente, mas configuração verbose. |
| **Produtividade** | ⭐⭐⭐ C# verboso para lógica de eventos simples. |
| **Comunidade** | ⭐⭐⭐⭐⭐ Maior, mas foco em 3D. |

**Desvantagens para este projeto:** Overhead desnecessário para jogo 2D simples, build lento, runtime maior.

### 2.3 LibGDX (Java/Kotlin) ❌

| Aspecto | Avaliação |
|---------|-----------|
| **Fidelidade Clickteam** | ⭐⭐ Framework baixo nível. Tudo manual (scene graph, input, audio). |
| **Performance 2D** | ⭐⭐⭐⭐⭐ Nativo, muito rápido. |
| **Tamanho APK** | ⭐⭐⭐⭐⭐ ~2-5 MB base. |
| **Input** | ⭐⭐⭐ Manual. Touch/gamepad = código próprio. |
| **Pipeline Assets** | ⭐⭐ AssetManager manual. TexturePacker externo. |
| **Produtividade** | ⭐⭐ Baixa. Muito código de infraestrutura. |
| **Comunidade** | ⭐⭐⭐ Madura, mas menor que Godot/Unity. |

**Desvantagens:** Esforço enorme para reimplementar o que Godot já dá pronto (scene system, UI, animações, particles).

### 2.4 SDL2 + OpenGL ES (C++) ❌

| Aspecto | Avaliação |
|---------|-----------|
| **Fidelidade Clickteam** | ⭐ Zero abstração. Tudo do zero. |
| **Performance 2D** | ⭐⭐⭐⭐⭐ Máximo controle. |
| **Tamanho APK** | ⭐⭐⭐⭐⭐ Mínimo (<1 MB). |
| **Input** | ⭐⭐ Manual total. |
| **Pipeline Assets** | ⭐ Zero. Stb_image, miniaudio, etc. tudo manual. |
| **Produtividade** | ⭐ Extrema baixa. Meses só de engine. |
| **Comunidade** | ⭐⭐ Bibliotecas separadas. |

**Desvantagens:** Inviável para prazo razoável. Reinventar a roda.

---

## 3. Decisão Final: **Godot 4.3+ (GDScript)**

### 3.1 Justificativa Resumida
> **Godot 4 oferece o melhor equilíbrio entre fidelidade à arquitetura do Clickteam Fusion (frames → scenes, eventos → sinais, globals → autoloads), performance 2D nativa excelente, pipeline de assets integrado, e produtividade máxima para reimplementar a lógica visual do Fusion em código limpo e manutenível.**

### 3.2 Versão Específica
- **Godot 4.3.stable** (ou 4.4 quando disponível)
- **Linguagem**: GDScript (tipagem estática opcional para performance)
- **Rendering**: Compatibility (GLES3) para máximo suporte de dispositivos
- **Export**: Android (ARM64 obrigatório, ARMv7 opcional, x86_64 para emulador)

### 3.3 Estrutura do Projeto Godot

```
ucn_plus_port/
├── project.godot                 # Configuração do projeto
├── export_presets.cfg            # Presets de export Android
├── src/
│   ├── autoloads/                # Singletons (Globals do Fusion)
│   │   ├── GameManager.gd        # Estado global, variáveis persistentes
│   │   ├── AudioManager.gd       # Música, SFX, mixagem, canais
│   │   ├── SaveSystem.gd         # Save/Load (substitui kcini.mfx)
│   │   ├── InputManager.gd       # Mapeamento Touch/Gamepad/Teclado
│   │   ├── AssetManager.gd       # Carregamento streaming de assets
│   │   └── RNGManager.gd         # PRNG replicando seed do Fusion
│   ├── scenes/                   # Frames do Fusion → Scenes
│   │   ├── main_menu.tscn
│   │   ├── character_select.tscn
│   │   ├── office.tscn           # Escritório principal
│   │   ├── camera_map.tscn       # Mapas de câmera
│   │   ├── shop.tscn
│   │   ├── achievements.tscn
│   │   ├── game_over.tscn
│   │   └── endings/              # Cenas de finais
│   ├── actors/                   # Objetos ativos (Animatronics, Player)
│   │   ├── animatronic_base.gd   # Classe base IA
│   │   ├── animatronic_[name].gd # Um por personagem
│   │   ├── office_systems.gd     # Portas, dutos, ventilação, energia
│   │   ├── camera_system.gd      # Monitor, troca de câmeras
│   │   └── jumpscare_manager.gd  # Sustos, game over
│   ├── ui/                       # UI Components
│   │   ├── hud.tscn              # HUD do jogo (energia, hora, etc)
│   │   ├── virtual_buttons.tscn  # Botões touch
│   │   ├── difficulty_slider.tscn
│   │   └── shop_item.tscn
│   └── resources/                # Resources customizados
│       ├── animatronic_data.tres # Tabelas de balanceamento
│       ├── camera_map_data.tres
│       └── shop_data.tres
├── assets/                       # Assets importados (gitignored, gerados)
│   ├── sprites/                  # Atlases de textura
│   ├── audio/                    # OGG/MP3
│   ├── fonts/                    # TTF
│   └── data/                     # JSON/CSV de balanceamento
├── tools/                        # Scripts de build/extração
│   ├── extract_dat.py            # Extrator do .dat Clickteam
│   ├── convert_assets.py         # Conversão para formatos Godot
│   └── build_apk.py              # Script de build automatizado
└── docs/                         # Documentação
    ├── AUDIT.md
    ├── STACK_DECISION.md
    ├── ROADMAP.md
    ├── OPTIMIZATION.md
    └── TESTING.md
```

### 3.4 Mapeamento Clickteam Fusion → Godot 4

| Clickteam Fusion | Godot 4 | Notas |
|------------------|---------|-------|
| **Frame** | **Scene (.tscn)** | Cada frame = scene separada. Transição = `change_scene_to_file()` |
| **Active Object** | **Node2D/CharacterBody2D** | Objetos com lógica própria |
| **Backdrop/Quick Backdrop** | **Sprite2D / TileMap** | Fundos estáticos |
| **Event Editor** | **GDScript + Signals** | Condições → `if`, Ações → funções, Eventos → `emit_signal()` |
| **Global Values/Strings** | **Autoload (Singleton)** | `GameManager.variable_name` |
| **Alterable Values (A-Z)** | **Variáveis de instância** | `self.value_a`, `self.value_b`... |
| **Flags** | **Bool flags** | `self.flag_1`, `self.flag_2`... |
| **Animation Sequences** | **AnimationPlayer / AnimatedSprite2D** | Spritesheets → AtlasTexture |
| **Sound/Music** | **AudioStreamPlayer2D/3D** | Canais = Bus de áudio |
| **INI Object (kcini)** | **ConfigFile / JSON** | Save/Load persistente |
| **Timer/Clock (kcclock)** | **Timer node / Time.get_ticks_msec()** | |
| **Mouse/Keyboard** | **InputEvent / InputManager** | Touch = Virtual Buttons |
| **Extensions (.mfx/.mvx)** | **GDScript Classes / GDExtension** | Reimplementar lógica |
| **Direct3D Render** | **RenderingServer (Vulkan/GLES3)** | Abstraído pelo Godot |
| **Layers** | **CanvasLayer / Z-index** | Ordem de desenho |
| **Qualifiers (Groups)** | **Groups (add_to_group)** | `get_tree().call_group()` |

### 3.5 Configurações de Export Android

```ini
; export_presets.cfg (resumo)
[preset.0]
name="Android Release"
platform="Android"
export_path="build/UCN_Plus_V2.1.3.apk"
runnable=true
dedicated_server=false
custom_template/release="templates/android_release.apk"
custom_template/debug="templates/android_debug.apk"

; Arquiteturas
export_arm64=true
export_armv7=false  ; Opcional, só se necessário para devices muito antigos
export_x86_64=true  ; Para emulador

; SDK
min_sdk=24          ; Android 7.0 (API 24)
target_sdk=34       ; Android 14

; Orientação
orientation="landscape"  ; UCN é landscape

; Permissões mínimas
permissions=["android.permission.WAKE_LOCK"]

; Configurações de runtime
gles3=true           ; Renderizador GLES3 (Compatibility)
vr_mode="none"
```

---

## 4. Riscos e Mitigações

| Risco | Probabilidade | Impacto | Mitigação |
|-------|---------------|---------|-----------|
| Assets de 1.6 GB não cabem no APK | Alta | Crítico | **Streaming assets**: carregar sob demanda via `ResourceLoader.load_threaded_request()` + cache em `user://` |
| Performance em low-end | Média | Alto | Batching, atlas, pooling, redução de draw calls, quality settings escaláveis |
| Diferença de PRNG (aleatoriedade) | Média | Médio | Reimplementar RNG do Fusion (Linear Congruential Generator conhecido) |
| Extensões .mfx complexas | Média | Médio | Priorizar reimplementação das essenciais (Get, Button, Clock, INI) |
| Áudio latência no Android | Baixa | Médio | AudioServer.latency_compensation, usar OGG Vorbis, preload crítico |

---

## 5. Aprovação

**Decisão**: Godot 4.3+ (GDScript)  
**Data**: 2026-12-05  
**Responsável**: Engenheiro Sênior de Portabilidade  
**Próxima Etapa**: Criação do ROADMAP.md e início do desenvolvimento do extrator de assets