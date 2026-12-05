# AUDIT.md - Auditoria e Extração do UCN Plus (Clickteam Fusion 2.5)

## 1. Informações Gerais do Arquivo Fonte

| Item | Detalhe |
|------|---------|
| **Jogo** | Ultimate Custom Night Plus (UCN Plus) |
| **Versão** | V.2.1.3 |
| **Engine Original** | Clickteam Fusion 2.5 (build 770 / R295.x) |
| **Desenvolvedor** | Arayatime (fangame developer) |
| **Créditos** | @scott cawthon (criador original de FNAF) |
| **Arquivos Fornecidos** | `UCN + V.2.1.3.exe` (962 KB) + `UCN + V.2.1.3.dat` (1.61 GB) + pasta `Modules/` |

### 1.1 Executável Principal (.exe)
- **Formato**: PE32 (Windows 32-bit GUI)
- **Arquitetura**: Intel i386 (x86)
- **Tamanho**: 962.048 bytes
- **SHA256**: `97606724fb349bd721aa3343c2e04d9636710fed2e0bb2c7995b2b5c5f4543ae`
- **Runtime**: Clickteam Fusion 2.5 (MMFS2.dll detectado nas imports)
- **Manifesto**: Versão 2.1.3.0

### 1.2 Arquivo de Dados (.dat)
- **Formato**: Clickteam Fusion Data File (PAMU format)
- **Magic**: `wwww` (0x77777777)
- **Marcador**: `PAMU` no offset 0x20
- **Versão do Runtime**: 770 (0x0203 = Fusion 2.5 build R295.x)
- **Tamanho**: 1.686.106.404 bytes (~1.61 GB)
- **Estrutura**: Múltiplos streams zlib comprimidos contendo assets, strings e dados binários

### 1.3 Pasta Modules/ (Extensões Clickteam)
| Arquivo | Tamanho | Tipo | Função Provável |
|---------|---------|------|-----------------|
| `ADSMFPlayer.dll` | 92 KB | DLL | Reprodução de áudio (MP3/OGG) |
| `Get.mfx` | 340 KB | MFX | Extensão "Get" (acesso a dados/objetos) |
| `KcButton.mfx` | 40 KB | MFX | Botões personalizados |
| `Perspective.mfx` | 15 KB | MFX | Efeitos de perspectiva 3D |
| `adshow.mfx` | 130 KB | MFX | Exibição de anúncios (provavelmente não usado) |
| `cctrans.dll` | 141 KB | DLL | Transições de tela |
| `clickteam-circular.mvx` | 32 KB | MVX | Movimento circular |
| `clickteam-sinewave.mvx` | 32 KB | MVX | Movimento senoidal |
| `kcclock.mfx` | 106 KB | MFX | Relógio/timer |
| `kcedit.mfx` | 32 KB | MFX | Caixa de edição de texto |
| `kcini.mfx` | 115 KB | MFX | Manipulação de arquivos INI (save/load) |
| `mmf2d3d11.dll` | 548 KB | DLL | Renderizador Direct3D 11 |
| `mmf2d3d8.dll` | 447 KB | DLL | Renderizador Direct3D 8 |
| `mmf2d3d9.dll` | 1.1 MB | DLL | Renderizador Direct3D 9 |
| `mmfs2.dll` | 510 KB | DLL | Runtime principal do Fusion 2.5 |
| `mp3flt.sft` | 24 KB | SFT | Filtro MP3 |
| `oggflt.sft` | 130 KB | SFT | Filtro OGG Vorbis |
| `parser.mfx` | 30 KB | MFX | Parser de expressões |
| `waveflt.sft` | 8 KB | SFT | Filtro WAV |

---

## 2. Análise da Estrutura do .dat (PAMU Format)

### 2.1 Header (Primeiros 64 bytes)
```
Offset 0x00: Magic "wwww" (4 bytes)
Offset 0x04: File ID: 0x12478749
Offset 0x08: Unknown: 0x20000000
Offset 0x0C: Unknown: 0x40000000
Offset 0x10: Number of initial chunks: 3
Offset 0x14: Zero padding (12 bytes)
Offset 0x20: Marker "PAMU" (4 bytes)
Offset 0x24: Runtime version: 770 (0x0203 = Fusion 2.5 R295.x)
Offset 0x28: Unknown: 3
Offset 0x2C: Number of TOC entries: 295 (0x127)
Offset 0x30: Offset to first data chunk: 74275 (0x12223)
Offset 0x34: Size1: 68
Offset 0x38: Size2: 112
Offset 0x3C: Size3: 60
Offset 0x40: First zlib stream begins
```

### 2.2 Strings Identificadas nos Primeiros Streams (UTF-16LE)
| Offset | Conteúdo | Significado |
|--------|----------|-------------|
| 0x98 | "UCN PLUS" | Nome do jogo |
| 0xC2 | "Arayatime" | Autor do fangame |
| 0xEC | "@scott cawthon" | Crédito ao criador original |
| 0x11D | "C:\Users\XPC\Downloads\UCN + V.2.1.3\" | Path de desenvolvimento |
| 0x17A | "C:\Users\XPC\Downloads\office ..." | Path adicional |
| 0x9FC | "Perspective.mfx", "clickteam-circular.mvx" | Extensões referenciadas |
| 0xA9D | "clickteam-circular.mvx" | Extensão de movimento |
| 0xAF1 | "clickteam-circular.mvx", "cctrans.dll" | Extensões referenciadas |

### 2.3 Streams Zlib Principais (Primeiros 20KB)
| Índice | Offset | Tamanho Descomprimido | Tipo Provável |
|--------|--------|----------------------|---------------|
| 0 | 0x40 | 112 bytes | Header binário (dimensões, flags) |
| 1 | 0x98 | 18 bytes | String "UCN PLUS" |
| 2 | 0xC2 | 20 bytes | String "Arayatime" |
| 3 | 0xEC | 30 bytes | String "@scott cawthon" |
| 4 | 0x11D | 110 bytes | Path string |
| 5 | 0x17A | 86 bytes | Path string |
| 6 | 0x1D7 | 1.352 bytes | Dados binários (16x16, 8bpp?) |
| 7 | 0x4AD | 2.352 bytes | Tabela/dados estruturados |
| 8 | 0x83A | 20 bytes | Estrutura binária |
| 9 | 0x860 | 12 bytes | Contadores/flags |
| 10 | 0x89E | 532 bytes | Dados binários |
| 11 | 0x9E1 | 16 bytes | Pequena estrutura |
| 12 | 0x9FC | 332 bytes | Nomes de extensões (MFX/MVX) |
| 13 | 0xA9D | 110 bytes | Nome de extensão |
| 14 | 0xAF1 | 118 bytes | Nomes de extensões |
| 15 | 0xB4D | 14.772 bytes | **Grande bloco de dados** |
| 16 | 0x1730 | 6.344 bytes | Bloco médio |

---

## 3. Mapeamento de Sistemas do Jogo (Inferido)

Com base no conhecimento do UCN original e do fangame "Plus", os sistemas a serem portados incluem:

### 3.1 Sistema Principal
- [ ] **Loop principal** - Gerenciamento de frames (60 FPS target)
- [ ] **Gerenciamento de estados** - Menu, Jogo, Pausa, Game Over, Loja, Conquistas
- [ ] **Save/Load** - Via extensão `kcini.mfx` (arquivos INI)

### 3.2 Seleção de Personagens
- [ ] **Roster completo** - Todos os animatrônicos do UCN + exclusivos do Plus
- [ ] **Dificuldade individual** - Slider 0-20 por personagem
- [ ] **Presets** - Desafios pré-definidos (ex: "Golden Freddy", "10/20 Mode")
- [ ] **Randomizador** - Seleção aleatória com seed

### 3.3 Mecânicas de Escritório (Office)
- [ ] **Monitor de Câmeras** - Múltiplos mapas, troca de visão
- [ ] **Portas Esquerda/Direita** - Botões de fechar/abrir, consumo de energia
- [ ] **Dutos Esquerdo/Direito** - Lanternas, ventilação
- [ ] **Ventilação** - Sistema de temperatura/oxigênio
- [ ] **Gerenciador de Energia** - Bateria finita, consumo por ação
- [ ] **Audio Lure** - Atrair animatrônicos com som
- [ ] **Heater/Cooler** - Controle de temperatura (se aplicável no Plus)

### 3.4 IA dos Animatrônicos (Core Gameplay)
- [ ] **Comportamento único por personagem** - Padrões de movimento, timings
- [ ] **Sistema de agressividade** - Nível 0-20 afeta frequência/velocidade
- [ ] **Jumpscares** - Animações de susto, tela de Game Over
- [ ] **Power-ups/Itens** - Death Coin, Faz-Coins, etc. (exclusivos Plus)
- [ ] **Mecânicas novas do Plus** - Personagens extras, mapas novos, finais alternativos

### 3.5 Sistemas de Meta-Jogo
- [ ] **Loja (Shop)** - Compra de skins, cutscenes, extras com Faz-Coins
- [ ] **Conquistas (Achievements)** - Desbloqueáveis
- [ ] **Múltiplos Finais** - Diferentes condições de vitória
- [ ] **Minigames** - Se existirem no Plus
- [ ] **Custom Night** - Configuração livre de personagens

### 3.6 Áudio e Visual
- [ ] **Trilha Sonora** - Músicas de ambiente, tensão, jumpscare
- [ ] **SFX** - Portas, passos, ventilação, buzzer, radio
- [ ] **Voice Lines** - Se houver
- [ ] **Sprites/Animações** - Todos os personagens, escritório, câmeras, UI
- [ ] **Efeitos Visuais** - Scanlines, CRT, transições (cctrans.dll), perspectiva

### 3.7 Input/Controles
- [ ] **Teclado (PC original)** - Setas, Espaço, Ctrl, Shift, 1-9, Mouse
- [ ] **Touch (Android)** - Botões virtuais, gestos, layout configurável
- [ ] **Gamepad** - Mapeamento padrão (D-pad, face buttons, triggers)

---

## 4. Limitações da Extração Atual

| Limitação | Impacto | Mitigação |
|-----------|---------|-----------|
| **Arquivo .dat de 1.6 GB** | Extração completa demorada | Extrair on-demand / streaming |
| **Sem código-fonte legível** | Lógica em eventos visuais do Fusion | Reimplementar por observação + engenharia reversa comportamental |
| **Formato proprietário PAMU** | Requer parser customizado | Desenvolver extrator baseado em specs conhecidas |
| **Extensões .mfx/.mvx** | Lógica nativa em DLLs | Reimplementar funcionalidade equivalente na engine alvo |
| **Direct3D 9/11 renderers** | Não portável diretamente | Usar Vulkan/OpenGL ES na engine alvo |
| **PRNG/aleatoriedade** | Seed desconhecida | Observar comportamento e replicar distribuição |

---

## 5. Próximos Passos Imediatos

1. **Desenvolver extrator completo do .dat** - Iterar sobre todos os 295+ streams zlib
2. **Catalogar todos os assets** - Sprites, áudio, fontes, dados de nível
3. **Documentar estruturas de dados** - Formatos de animação, mapas de câmera, tabelas de IA
4. **Criar STACK_DECISION.md** - Escolha da engine Android
5. **Criar ROADMAP.md** - Plano modular de port

---

## 6. Ferramentas Necessárias

- [ ] Parser Python para formato PAMU/Clickteam .dat
- [ ] Conversor de assets (sprites → atlas, áudio → OGG/MP4)
- [ ] Visualizador de eventos Fusion (para documentar lógica)
- [ ] Ferramenta de diff comportamental (PC vs Android)

---

*Documento gerado em: 2026-12-05*
*Baseado em análise preliminar dos arquivos fornecidos*