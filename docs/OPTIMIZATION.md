# OPTIMIZATION.md - Otimizações Mobile Aplicadas

## Visão Geral

| Métrica | Target | Status |
|---------|--------|--------|
| **FPS Mid-range** | 60 FPS estável | 🟡 Em desenvolvimento |
| **FPS Low-end** | 30 FPS mínimo | 🟡 Em desenvolvimento |
| **Tamanho APK** | < 100 MB | 🟡 Planejado |
| **Memória RAM** | < 300 MB | 🟡 Planejado |
| **Tempo de Load Inicial** | < 10s | 🟡 Planejado |
| **Battery Drain** | < 5%/hora | 🟡 Planejado |

---

## 1. Rendering Optimizations

### 1.1 Texture Atlasing
- **Estratégia**: Agrupar sprites por cena/sistema em atlases de 2048x2048
- **Compressão**: ETC2 para Android (ASTC opcional para high-end)
- **Mipmaps**: Desligados para UI/sprites 2D (exceto backgrounds distantes)
- **Filter**: Nearest para pixel art, Linear para backgrounds

```gdscript
# Configuração no project.godot
rendering/quality/2d/canvas_textures/max_size = 2048
rendering/quality/2d/batching/use_batching = true
rendering/quality/2d/batching/max_join_item_commands = 500
```

### 1.2 Sprite Batching
- Godot 4 faz batching automático de sprites com mesma textura
- **Ordenação por Z-index** crítica para maximizar batching
- **CanvasLayers** separados para: Background (0), Game (10), UI (100), Jumpscare (1000)

### 1.3 Shader Otimizado
- **CRT/Scanlines**: Single-pass fragment shader
- **Static Noise**: Procedural, sem texture lookup
- **Vignette**: Cálculo matemático simples
- **Mobile**: Versão simplificada (menos loops) para preset Low

```glsl
// Shader CRT otimizado para mobile
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float time;
uniform float intensity : hint_range(0, 1) = 0.3;

void fragment() {
    vec2 uv = SCREEN_UV;
    vec4 color = texture(screen_texture, uv);
    
    // Scanlines - single sin call
    float scanlines = sin(uv.y * 720.0 + time * 30.0) * intensity;
    color.rgb -= scanlines;
    
    // Vignette - math only
    float dist = distance(uv, vec2(0.5));
    color.rgb *= 1.0 - smoothstep(0.3, 0.7, dist) * 0.5;
    
    COLOR = color;
}
```

---

## 2. Memory Management

### 2.1 Object Pooling
| Pool | Tamanho | Objetos |
|------|---------|---------|
| **SFX Players** | 32 | AudioStreamPlayer2D |
| **Jumpscare Overlays** | 5 | ColorRect + AnimatedSprite2D |
| **Particles** | 20 | Particles2D (dust, static) |
| **UI Popups** | 10 | PanelContainer |

```gdscript
# Exemplo: SFX Pool no AudioManager
const SFX_POOL_SIZE = 32
var _sfx_pool: Array[AudioStreamPlayer2D] = []

func _ready():
    for i in range(SFX_POOL_SIZE):
        var p = AudioStreamPlayer2D.new()
        p.bus = "SFX"
        add_child(p)
        _sfx_pool.append(p)

func play_sfx(id: String) -> AudioStreamPlayer2D:
    var player = _sfx_pool[_pool_index]
    _pool_index = (_pool_index + 1) % SFX_POOL_SIZE
    player.stream = _get_stream(id)
    player.play()
    return player
```

### 2.2 Asset Streaming (AssetManager)
- **Critical Assets**: Pré-carregados no boot (office, main chars, SFX essenciais)
- **Night Assets**: Carregados assincronamente no início da noite
- **Cache LRU**: Max 200 MB, limpeza automática ao passar 180 MB
- **Threaded Loading**: `ResourceLoader.load_threaded_request()` para assets > 1MB

### 2.3 Garbage Collection Reduction
- **Zero allocation** no `_process()`: Reusar arrays/dicionários
- **Object pooling** para todos os objetos frequentes
- **Typed arrays** onde possível: `var arr: Array[Vector2] = []`
- **Evitar `new()`** em loops: Pré-alocar

---

## 3. CPU Optimizations

### 3.1 Animatronic AI
- **Fixed Update Order**: Determinístico, permite otimização de cache
- **Early Exit**: Verificar condições baratas primeiro (distância, timers)
- **RNG Por Instância**: Evita contenção no RNG global
- **Decision Throttling**: Só decidir quando `timer >= next_decision_time`

```gdscript
func _process(delta):
    for char_id in _update_order:  # Ordem fixa, cache-friendly
        var inst = _active[char_id]
        if inst.state in [INACTIVE, DEACTIVATED]: continue
        
        inst.ai_timer += delta
        if inst.ai_timer < inst.next_decision_time: continue  # Early exit
        
        _make_decision(inst)  # Lógica pesada só quando necessário
        inst.ai_timer = 0.0
```

### 3.2 Spatial Queries
- **Grid-based** para câmeras/escritório (O(1) lookup)
- **Distance squared** para comparações (evita sqrt)
- **Layer masks** para raycasts/overlaps

### 3.3 Audio
- **Bus system** nativo do Godot (C++ side)
- **Streaming** para músicas longas (`AudioStreamOGGVorbis`)
- **Preload** apenas SFX curtos (< 5s)
- **Ducking** via bus volume (não per-sample)

---

## 4. GPU Optimizations

### 4.1 Draw Call Reduction
| Técnica | Impacto |
|---------|---------|
| Texture Atlasing | -80% draw calls |
| Sprite Batching | -60% draw calls |
| UI em CanvasLayer separado | Evita re-render game |
| Visibility culling | Não renderiza off-screen |

### 4.2 Texture Settings
```ini
# Import presets (import_presets.json)
[sprites]
compress/mode = 2           # VRAM Compressed
compress/lossy_quality = 0.7
mipmaps/generate = false
flags/filter = true         # Linear para scale
flags/repeat = false

[audio/music]
loop = true
compress/mode = 1           # Vorbis

[audio/sfx]
loop = false
compress/mode = 0           # PCM (baixa latência)
```

### 4.3 Resolution Scaling
- **Render Target**: 1280x720 base
- **Low Preset**: 960x540 (75%) → upscale bilinear
- **Dynamic**: Ajustar em runtime se FPS < target

---

## 5. Battery & Thermal

### 5.1 Frame Rate Control
```gdscript
# No GameManager
func _apply_settings():
    match settings["graphics/fps_cap"]:
        30: Engine.max_fps = 30
        60: Engine.max_fps = 60
        0: Engine.max_fps = 0  # Uncapped (benchmark)
```

### 5.2 Wake Lock
- **Apenas durante gameplay** (`android.permission.WAKE_LOCK`)
- **Liberar** em menus/pausa
- **Dim screen** opcional em low battery

### 5.3 Thermal Throttling Detection
```gdscript
func _check_thermal() -> void:
    # Android: PowerManager.getThermalHeadroom()
    # Se throttle detectado -> reduzir quality preset automaticamente
    pass
```

---

## 6. Profiling Tools

### 6.1 Android Studio Profiler
- **CPU**: Identificar hotspots no `_process` / AI
- **Memory**: Leaks, GC pressure, cache size
- **Energy**: Battery drain por componente

### 6.2 Perfetto (System Tracing)
```bash
# Capturar trace
adb shell perfetto -c - <<EOF
duration_ms: 30000
buffers: { size_kb: 65536 }
data_sources: {
  config { name: "android.power" }
  config { name: "android.gpu" }
  config { name: "android.cpu" }
}
EOF > trace.pb
```

### 6.3 Godot Debugger
- **Remote Debug**: `godot --remote-debug localhost:6007`
- **Profiler**: `Performance` tab no editor
- **Visual**: `Debug > Visible Collision Shapes`, `Navigation`

---

## 7. Benchmarks Alvo

| Dispositivo | CPU/GPU | Preset | FPS Médio | RAM | Battery/h |
|-------------|---------|--------|-----------|-----|-----------|
| **Samsung S24** | Snapdragon 8 Gen 3 | High | 60 | 180 MB | 4% |
| **Pixel 7a** | Tensor G2 | High | 60 | 170 MB | 5% |
| **Xiaomi 13T** | Dimensity 8200 | Medium | 60 | 150 MB | 5% |
| **Moto G84** | Snapdragon 695 | Medium | 55-60 | 140 MB | 6% |
| **Galaxy A14** | Helio G80 | Low | 30-35 | 120 MB | 7% |

---

## 8. Checklist de Otimização por Fase

### Fase 1-2 (Core Systems) ✅
- [ ] Object pooling implementado
- [ ] AssetManager com cache LRU
- [ ] Zero-allocation _process()
- [ ] RNG por instância

### Fase 3 (Gameplay) 🟡
- [ ] AI decision throttling
- [ ] Spatial grid para câmeras
- [ ] Early exits em loops

### Fase 4 (Meta-game) 🟡
- [ ] UI virtualizada (ScrollContainer)
- [ ] Lazy load de assets da loja

### Fase 5 (Polish) 🟡
- [ ] Texture atlases finais
- [ ] Shader variants por quality
- [ ] Dynamic resolution scaling
- [ ] Thermal throttling handling

---

## 9. Métricas de Sucesso

| Métrica | Pass | Fail |
|---------|------|------|
| **Cold Start** | < 8s | > 15s |
| **Night Load** | < 3s | > 5s |
| **Frame Time (P50)** | < 10ms | > 16ms |
| **Frame Time (P99)** | < 16ms | > 33ms |
| **Memory (steady)** | < 250 MB | > 400 MB |
| **APK Size** | < 80 MB | > 150 MB |
| **Battery (1h gameplay)** | < 6% | > 10% |

---

*Documento vivo - atualizado conforme otimizações são aplicadas e validadas*
*Iniciado: 2026-12-05*