#!/data/data/com.termux/files/usr/bin/bash
# Script para fazer push para GitHub

set -e

REPO_URL="https://github.com/LK-Code00/UCN-.git"
BRANCH="main"

echo "🚀 Preparando push para GitHub..."

# Verificar se já tem remote
if git remote get-url origin 2>/dev/null; then
    echo "Remote 'origin' já existe"
    git remote set-url origin "$REPO_URL"
else
    echo "Adicionando remote origin..."
    git remote add origin "$REPO_URL"
fi

# Verificar status
echo "📋 Status do git:"
git status --short

# Adicionar todos os arquivos
echo "📦 Adicionando arquivos..."
git add .

# Verificar se há mudanças para commit
if git diff --cached --quiet; then
    echo "Nenhuma mudança para commit"
else
    echo "💾 Fazendo commit..."
    git commit -m "UCN Plus Android Port - Initial commit

- Complete Godot 4.3 project structure
- 7 Autoloads: GameManager, AudioManager, SaveSystem, InputManager, AssetManager, RNGManager, AnimatronicManager
- 14 Scenes: MainMenu, CharacterSelect, Office, Shop, Achievements, Endings, Settings, GameOver, CustomNightSetup
- 9 Animatronic AIs: Freddy, Bonnie, Chica, Foxy, Golden Freddy, Puppet, Balloon Boy, Mangle, Springtrap
- Core Systems: OfficeSystems, CameraSystem, HUD, VirtualButtons
- Data-driven: Animatronics, CameraMaps, Shop, Achievements, Endings
- Tools: extract_dat_v2, convert_assets, build_apk, parity_validator, verify_project
- GitHub Actions CI/CD for Android builds
- Placeholder assets for immediate testing"
fi

# Push
echo "🚀 Enviando para GitHub..."
git push -u origin "$BRANCH" --force

echo "✅ Push concluído!"
echo "🔗 Repositório: https://github.com/LK-Code00/UCN-"
echo "⚙️ Actions: https://github.com/LK-Code00/UCN-/actions"