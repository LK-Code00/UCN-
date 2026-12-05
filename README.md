# UCN Plus - Android Port

Port completo e fiel do fangame "Ultimate Custom Night Plus" (UCN Plus) para Android, reimplementado em Godot 4.

## 📋 Visão Geral

| Item | Detalhe |
|------|---------|
| **Jogo Original** | Ultimate Custom Night Plus V.2.1.3 |
| **Engine Original** | Clickteam Fusion 2.5 (Build 770/R295.x) |
| **Engine de Port** | Godot 4.3+ (GDScript) |
| **Plataforma Alvo** | Android (ARM64, minSdk 24) |
| **Orientação** | Paisagem (Landscape) |

## 🎯 Objetivos do Port

- ✅ **Fidelidade 100%**: Todos os personagens, mecânicas, assets, áudio, UI e comportamento idênticos ao original
- ✅ **Performance Mobile**: 60 FPS em mid-range, 30 FPS mínimo em low-end
- ✅ **Controles Touch Nativos**: Layout configurável + suporte a gamepad físico
- ✅ **Streaming de Assets**: APK < 100 MB, assets pesados (1.6 GB) carregados sob demanda
- ✅ **Save/Load Compatível**: Mesma progressão, conquistas, unlocks

## 📁 Estrutura do Projeto

```
ucn_plus_port/
├── project.godot              # Configuração do projeto Godot
├── export_presets.cfg         # Presets de export Android (Debug/Release)
├── README.md                  # Este arquivo
├── assets/                    # Assets importados (gitignored)
│   ├── sprites/               # Atlases de textura
│   ├── audio/                 # OGG (música) / WAV (SFX)
│   ├── fonts/                 # TTF
│   └── data/                  # JSON/CSV de balanceamento
├── src/
│   ├── autoloads/             # Singletons (GameManager, AudioManager, etc.)
│   ├── scenes/                # Cenas principais (Menu, Office, Camera, etc.)
│   ├── actors/                # Atores (Anmatronics, OfficeSystems, CameraSystem)
│   ├── ui/                    # Componentes UI (HUD, VirtualButtons)
│   └── resources/             # Resources customizados (AnimatronicData, CameraMaps)
├── tools/
│   ├── extract_dat.py         # Extrator do arquivo .dat Clickteam
│   ├── extract_dat_v2.py      # Extrator melhorado (separa assets concatenados)
│   ├── convert_assets.py      # Conversor para formatos Godot
│   └── build_apk.py           # Script de build automatizado
└── docs/
    ├── AUDIT.md               # Auditoria e extração do Clickteam
    ├── STACK_DECISION.md      # Justificativa da engine Godot
    ├── ROADMAP.md             # Plano modular de desenvolvimento
    ├── OPTIMIZATION.md        # Otimizações aplicadas (a ser preenchido)
    └── TESTING.md             # Relatório de testes (a ser preenchido)
```

## 🛠️ Requisitos de Desenvolvimento

- **Godot 4.3+** (stable)
- **Python 3.10+** (para ferramentas de extração/conversão)
- **Android SDK** (para build e teste)
- **Git** (controle de versão)

### Dependências Python
```bash
pip install pillow  # Para conversão de imagens
```

## 🚀 Como Buildar

### 1. Preparação (Primeira vez)
```bash
# Clonar/entrar no projeto
cd ucn_plus_port

# Extrair assets do arquivo .dat original
python3 tools/extract_dat_v2.py "/caminho/para/UCN + V.2.1.3.dat" assets_v2 --limit-mb 200

# Converter assets para formato Godot
python3 tools/convert_assets.py assets_v2 .
```

### 2. Abrir no Godot
```bash
# Abrir editor
godot --editor

# Ou rodar direto
godot
```

### 3. Exportar para Android
```bash
# Via linha de comando
godot --headless --export-release "Android Release"

# Ou via editor: Project → Export → Android Release → Export
```

### 4. Build Automatizado
```bash
python3 tools/build_apk.py --release --sign
```

## 🎮 Controles

### Touch (Padrão)
| Ação | Botão Virtual |
|------|---------------|
| Porta Esquerda | Canto inferior esquerdo |
| Luz Duto Esquerdo | Meio esquerdo |
| Monitor | Centro inferior |
| Audio Lure | Centro (botão grande) |
| Ventilação | Centro-direito |
| Porta Direita | Canto inferior direito |
| Luz Duto Direito | Meio direito |
| Aquecedor | Canto superior direito |

### Gamepad (SDL Standard)
| Ação | Botão |
|------|-------|
| Navegar Menus | D-Pad / Left Stick |
| Confirmar | A (Cross) |
| Cancelar/Voltar | B (Circle) |
| Porta Esquerda | L1 / LB |
| Porta Direita | R1 / RB |
| Luz Esquerda | L2 / LT |
| Luz Direita | R2 / RT |
| Monitor | Y (Triangle) |
| Audio Lure | X (Square) |
| Pausa | Start / Options |

### Teclado (PC Original)
| Ação | Tecla |
|------|-------|
| Porta Esquerda | Q |
| Porta Direita | E |
| Luz Esquerda | Z |
| Luz Direita | C |
| Monitor | TAB / M |
| Audio Lure | SHIFT |
| Câmeras 1-9 | 1-9 |
| Pausa | ESC / P |

## 📦 Assets e Streaming

O arquivo `.dat` original tem **1.6 GB**. Para mobile:

1. **APK Base** (< 100 MB): Assets críticos (office, menus, chars principais, SFX essenciais)
2. **Streaming** (`user://cache/`): Demais assets baixados/carregados sob demanda
3. **Cache LRU**: Máximo 200 MB, limpeza automática

## 🔧 Configurações de Qualidade

| Preset | FPS Target | Texturas | Shaders | Dispositivos |
|--------|------------|----------|---------|--------------|
| **Low** | 30 | 512px, ETC2 | Desligados | Low-end (2018-) |
| **Medium** | 60 | 1024px, ETC2 | Scanlines | Mid-range (2020+) |
| **High** | 60 | 2048px, ASTC | CRT + Scanlines | High-end (2022+) |

## 🧪 Testes

### Checklist de Paridade
- [ ] Todos os 50+ personagens comportam-se idênticos ao PC
- [ ] Dificuldade 0-20 escala corretamente
- [ ] Energia drena na mesma taxa
- [ ] Portas, luzes, dutos, ventilação timing exato
- [ ] Todos jumpscares (animação, som, duração)
- [ ] Loja, conquistas, finais desbloqueiam igual
- [ ] Save/load preserva progresso

### Dispositivos de Teste
| Categoria | Exemplos | Target |
|-----------|----------|--------|
| High-end | Snapdragon 8 Gen 3, Dimensity 9300 | 60 FPS estável |
| Mid-range | Snapdragon 7 Gen 1, Dimensity 1080 | 60 FPS estável |
| Low-end | Snapdragon 680, Helio G99 | 30 FPS mínimo |
| Tablet | iPad/Android tablets | Layout adaptado |
| Emulador | x86_64 | CI/CD |

## 📝 Documentação

- [`AUDIT.md`](docs/AUDIT.md) - Análise completa do arquivo .dat Clickteam
- [`STACK_DECISION.md`](docs/STACK_DECISION.md) - Por que Godot 4
- [`ROADMAP.md`](docs/ROADMAP.md) - Plano modular de 20 semanas
- [`OPTIMIZATION.md`](docs/OPTIMIZATION.md) - Otimizações (em progresso)
- [`TESTING.md`](docs/TESTING.md) - Relatório de testes (em progresso)

## ⚖️ Licença e Créditos

**UCN Plus** é um fangame criado por **Arayatime**, baseado em **Five Nights at Freddy's** de **Scott Cawthon**.

Este port é um projeto de **engenharia reversa educacional** para preservação e portabilidade. Não contém assets originais redistribuídos - requer arquivos do jogo original.

### Créditos Técnicos
- **Clickteam Fusion 2.5** - Engine original
- **Godot Engine 4** - Engine de port
- **CTFAK/NebulaFD** - Referências de formato .dat
- **Comunidade FNAF** - Documentação de mecânicas

## 🤝 Contribuindo

1. Fork o projeto
2. Crie branch: `git checkout -b feature/nova-mecanica`
3. Commit: `git commit -m 'Add: nova mecânica X'`
4. Push: `git push origin feature/nova-mecanica`
5. Abra Pull Request

### Padrões de Código
- GDScript com tipagem estática (`var x: int = 0`)
- Comentários mapeando Clickteam → Godot
- Nomes em `snake_case` para variáveis, `PascalCase` para classes
- Sinais para comunicação entre sistemas

## 📞 Suporte

- **Issues**: Bug reports, feature requests
- **Discussions**: Dúvidas técnicas, design decisions
- **Wiki**: Documentação técnica detalhada

---

**Status**: 🚧 Em desenvolvimento ativo - Fase 0/1 (Extração + Core Systems)
**Última atualização**: 2026-12-05