# TESTING.md - Plano e Relatório de Testes

## Estratégia de Testes

### Pirâmide de Testes
```
         /\
        /  \     E2E / Device Tests (5%)
       /____\    
      /      \   Integration Tests (15%)
     /________\ 
    /          \ Unit Tests (80%)
   /____________\
```

| Nível | Ferramenta | Cobertura Alvo |
|-------|------------|----------------|
| **Unit** | GDUnit4 / Gut | 80%+ core systems |
| **Integration** | Godot Test Runner | Sistemas cruzados |
| **Device** | Manual + Automated | 100% features críticas |

---

## 1. Testes Unitários (GDUnit4)

### 1.1 GameManager
```gdscript
# tests/unit/game_manager_test.gd
extends UnitTest

func test_night_progression():
    GameManager.current_night = 1
    GameManager._win_night()
    assert_equals(GameManager.current_night, 2)

func test_faz_coins():
    GameManager.faz_coins = 100
    assert_true(GameManager.spend_faz_coins(50))
    assert_equals(GameManager.faz_coins, 50)
    assert_false(GameManager.spend_faz_coins(100))

func test_difficulty_scaling():
    GameManager.set_character_difficulty("freddy", 10)
    assert_equals(GameManager.get_character_difficulty("freddy"), 10)
    GameManager.set_character_difficulty("freddy", 25)  # Clamp
    assert_equals(GameManager.get_character_difficulty("freddy"), 20)
```

### 1.2 RNGManager
```gdscript
func test_deterministic():
    RNGManager.set_global_seed(12345)
    var a = RNGManager.randi_range(0, 100)
    var b = RNGManager.randi_range(0, 100)
    
    RNGManager.set_global_seed(12345)
    assert_equals(RNGManager.randi_range(0, 100), a)
    assert_equals(RNGManager.randi_range(0, 100), b)

func test_distribution():
    RNGManager.set_global_seed(42)
    var counts = {}
    for i in range(10000):
        var v = RNGManager.randi_range(0, 9)
        counts[v] = counts.get(v, 0) + 1
    
    # Chi-square test para uniformidade
    for v in range(10):
        assert_true(abs(counts[v] - 1000) < 200)  # 2 sigma
```

### 1.3 OfficeSystems
```gdscript
func test_power_drain():
    OfficeSystems._reset_systems()
    OfficeSystems.set_door_left(true)
    OfficeSystems.set_door_right(true)
    
    var initial = OfficeSystems.get_power()
    OfficeSystems._update_power(1.0)  # 1 segundo
    var after = OfficeSystems.get_power()
    
    # Base 0.5 + 2 portas * 5.0 = 10.5%/seg
    assert_near(initial - after, 10.5, 0.1)

func test_music_box():
    OfficeSystems._reset_systems()
    var initial = OfficeSystems.get_music_box_winding()
    OfficeSystems._update_music_box(1.0)
    var after = OfficeSystems.get_music_box_winding()
    
    assert_near(initial - after, 2.0, 0.1)  # 2%/seg drain
```

### 1.4 AnimatronicManager
```gdscript
func test_spawn():
    var chars = {"freddy": 10, "foxy": 5}
    AnimatronicManager.start_night(1, chars, 12345)
    
    assert_equals(AnimatronicManager.get_active_count(), 2)
    assert_true(AnimatronicManager.get_animatronic_state("freddy") == AnimatronicManager.AnimatronicState.IDLE)

func test_foxy_pattern():
    AnimatronicManager.start_night(1, {"foxy": 20}, 12345)
    var inst = AnimatronicManager._active_animatronics["foxy"]
    
    # Foxy começa no Pirate Cove
    assert_equals(inst.current_location, "pirate_cove")
```

---

## 2. Testes de Integração

### 2.1 Night Flow Completo
```gdscript
# tests/integration/night_flow_test.gd
extends IntegrationTest

func test_full_night_cycle():
    # Setup
    GameManager.current_night = 1
    GameManager.selected_characters = {"freddy": 1, "bonnie": 1}
    GameManager.change_state(GameManager.GameState.PLAYING)
    
    # Simular 6 horas (time acceleration)
    for hour in range(6):
        GameManager.advance_hour()
        await get_tree().create_timer(0.1).timeout
        # Verificar estado
        assert_true(GameManager.is_playing())
    
    # Deve vencer
    assert_equals(GameManager.current_state, GameManager.GameState.ENDING_CUTSCENE)
```

### 2.2 Audio + Gameplay Sync
```gdscript
func test_jumpscare_audio_ducking():
    AudioManager.play_music("office_ambience")
    var music_vol_before = AudioManager.get_bus_volume("Music")
    
    AudioManager.play_jumpscare("freddy")
    await get_tree().create_timer(0.1).timeout
    
    var music_vol_during = AudioManager.get_bus_volume("Music")
    assert_true(music_vol_during < music_vol_before - 20)  # -20dB ducking
    
    await get_tree().create_timer(2.0).timeout
    var music_vol_after = AudioManager.get_bus_volume("Music")
    assert_near(music_vol_after, music_vol_before, 1.0)
```

### 2.3 Save/Load Roundtrip
```gdscript
func test_save_load_preserves_state():
    # Jogar uma noite
    GameManager.current_night = 3
    GameManager.faz_coins = 5000
    GameManager.unlocked_skins.append("golden_freddy")
    GameManager.settings["graphics/vsync"] = false
    
    SaveSystem.save_game(1)
    
    # Novo jogo
    GameManager.current_night = 1
    GameManager.faz_coins = 0
    GameManager.unlocked_skins.clear()
    GameManager.settings["graphics/vsync"] = true
    
    # Carregar
    assert_true(SaveSystem.load_game(1))
    
    assert_equals(GameManager.current_night, 3)
    assert_equals(GameManager.faz_coins, 5000)
    assert_true("golden_freddy" in GameManager.unlocked_skins)
    assert_false(GameManager.settings["graphics/vsync"])
```

---

## 3. Testes de Dispositivo (Manual + Automatizado)

### 3.1 Matriz de Dispositivos

| Prioridade | Dispositivo | CPU/GPU | RAM | Android | Testes |
|------------|-------------|---------|-----|---------|--------|
| **P0** | Pixel 7 / S23 | High | 8GB | 14 | Full regression |
| **P0** | Emulator x86_64 | - | 4GB | 14 | CI/CD |
| **P1** | Pixel 6a / A54 | Mid | 6-8GB | 13-14 | Gameplay + Performance |
| **P1** | Tablet (Tab S9) | High | 8-12GB | 13-14 | Layout + Touch |
| **P2** | Moto G / A14 | Low | 4GB | 13 | Low preset, 30 FPS |
| **P2** | Device antigo (2019) | Low | 3GB | 10 | Compatibilidade |

### 3.2 Checklist por Sessão de Teste

#### Sessão 1: Smoke Test (15 min)
- [ ] App instala e abre
- [ ] Main menu carrega
- [ ] Música toca
- [ ] Navegação touch/gamepad funciona
- [ ] Character select abre
- [ ] Pode iniciar noite
- [ ] Office renderiza
- [ ] Portas abrem/fecham
- [ ] Monitor abre/fecha
- [ ] Game over funciona
- [ ] Volta ao menu

#### Sessão 2: Gameplay Completo (60 min)
- [ ] Noite 1 com 5 chars difficulty 1
- [ ] Verificar power drain correto
- [ ] Verificar animatrônicos movem
- [ ] Testar portas bloqueiam
- [ ] Testar luzes revelam
- [ ] Testar audio lure
- [ ] Chegar 6 AM = vitória
- [ ] Recompensa Faz-Coins correta
- [ ] Próxima noite desbloqueia

#### Sessão 3: Stress Test (30 min)
- [ ] Custom Night: All 20 mode
- [ ] 10+ animatrônicos ativos
- [ ] Power out scenario
- [ ] Múltiplos jumpscares
- [ ] Monitor spam (abrir/fechar rápido)
- [ ] Verificar memory leaks
- [ ] Verificar FPS estável

#### Sessão 4: Meta-game (30 min)
- [ ] Shop: comprar skins
- [ ] Achievements: desbloquear
- [ ] Endings: visualizar
- [ ] Settings: persistir
- [ ] Save slots: múltiplos
- [ ] Continue game: carrega estado

#### Sessão 5: Edge Cases (30 min)
- [ ] Rotacionar tela (se suportado)
- [ ] Minimizar/restaurar app
- [ ] Chamada telefônica durante gameplay
- [ ] Battery low warning
- [ ] Storage full
- [ ] Network disconnect (se online features)
- [ ] Input: gamepad connect/disconnect
- [ ] Input: touch + gamepad simultâneo

---

## 4. Testes de Paridade (PC vs Android)

### 4.1 Metodologia Side-by-Side
1. **Gravar gameplay PC** (OBS, 60 FPS, lossless)
2. **Gravar gameplay Android** (scrcpy ou capture card)
3. **Comparar frame a frame** (ferramenta customizada)
4. **Métricas**: Timing de ataques, posição animatrônicos, power drain

### 4.2 Checklist de Paridade por Sistema

| Sistema | Critério de Aceitação | Status |
|---------|----------------------|--------|
| **Freddy** | Move a cada X seg, ri antes, ataca porta esquerda | 🟡 |
| **Bonnie** | Câmera 1→2→4→5→Porta Esq, velocidade Y | 🟡 |
| **Chica** | Câmera 1→2→6→7→Porta Dir, velocidade Y | 🟡 |
| **Foxy** | Pirate Cove → West Hall → Porta Esq, corre se não observado | 🟡 |
| **Golden Freddy** | Condição especial (câmera 2B), jumpscare único | 🟡 |
| **Puppet** | Music box drain, ataca se 0, para se winding | 🟡 |
| **Balloon Boy** | Desliga luzes, risada, não mata | 🟡 |
| **Mangle** | Teto → Duto → Porta, som de estática | 🟡 |
| **Springtrap** | Audio lure follow, velocidade variável | 🟡 |
| **Power** | Drain base + ações = taxa exata PC | 🟡 |
| **Doors** | Fechar/abrir 0.5s, som, luz indicadora | 🟡 |
| **Lights** | Toggle instantâneo, revela animatrônico | 🟡 |
| **Monitor** | Navegação 1-9, estática, audio lure, power drain | 🟡 |
| **Jumpscares** | Frame-perfect, som volume máximo, duração | 🟡 |
| **Shop** | Preços, unlocks, preview | 🟡 |
| **Achievements** | Condições, recompensas, notificação | 🟡 |
| **Endings** | Condições de desbloqueio, cutscene | 🟡 |

---

## 5. Automação CI/CD

### 5.1 GitHub Actions Workflow
```yaml
# .github/workflows/test.yml
name: Test & Build

on: [push, pull_request]

jobs:
  unit-tests:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Setup Godot
        uses: firebelley/godot-export@v5
        with:
          godot_version: 4.3
      - name: Run Unit Tests
        run: godot --headless --script tests/run_unit_tests.gd

  integration-tests:
    runs-on: ubuntu-latest
    needs: unit-tests
    steps:
      - uses: actions/checkout@v4
      - name: Setup Godot
        uses: firebelley/godot-export@v5
      - name: Run Integration Tests
        run: godot --headless --script tests/run_integration_tests.gd

  build-android:
    runs-on: ubuntu-latest
    needs: integration-tests
    if: github.ref == 'refs/heads/main'
    steps:
      - uses: actions/checkout@v4
      - name: Build Debug APK
        run: python3 tools/build_apk.py --debug
      - name: Upload Artifact
        uses: actions/upload-artifact@v4
        with:
          name: debug-apk
          path: build/*.apk
```

### 5.2 Device Farm (Opcional)
- **Firebase Test Lab** para matrix de dispositivos
- **Bitrise / CircleCI** para device farm dedicado

---

## 6. Bug Tracking Template

```markdown
## Bug Report

**Título**: [Sistema] Descrição breve

**Severidade**: Critical / High / Medium / Low

**Plataforma**: Android [versão] / Device [modelo] / Godot [versão]

**Reprodução**:
1. Passo 1
2. Passo 2
3. Resultado esperado vs atual

**Evidência**:
- Logcat anexado
- Screenshot/video
- Save file se aplicável

**Análise**:
- Causa raiz (se conhecida)
- Sistema afetado

**Fix**: Descrição da correção
**Teste de Regressão**: Como validar
```

---

## 7. Relatório de Release

### Release Candidate Checklist
- [ ] Todos unit tests passam
- [ ] Todos integration tests passam
- [ ] Smoke test em 3+ dispositivos
- [ ] Gameplay completo em 2+ dispositivos
- [ ] Performance targets atingidos
- [ ] Zero crashes/ANRs em 1h gameplay
- [ ] Memory leaks: nenhum detectado
- [ ] APK assinado e verificado
- [ ] AAB gerado para Play Store
- [ ] Changelog atualizado
- [ ] Version bump (semver)

### Métricas Finais por Release
| Métrica | Valor | Target |
|---------|-------|--------|
| Unit Test Coverage | % | > 80% |
| Integration Pass Rate | % | 100% |
| Device Test Pass Rate | % | 100% P0, >90% P1 |
| APK Size | MB | < 100 |
| Cold Start | s | < 8 |
| Avg FPS (Mid) | FPS | 60 |
| Min FPS (Low) | FPS | 30 |
| Battery Drain | %/h | < 6 |

---

*Documento vivo - atualizado a cada sprint e release*
*Iniciado: 2026-12-05*