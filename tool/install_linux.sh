#!/usr/bin/env bash
# Compila e instala o Cadence no Linux, só para o usuário atual (sem sudo).
#   tool/install_linux.sh            instala ou atualiza
#   tool/install_linux.sh --remover  tira o programa; os dados ficam
set -euo pipefail
cd "$(dirname "$0")/.."

id=com.nextinfor.mycadence
data="${XDG_DATA_HOME:-$HOME/.local/share}"
# Fora da pasta de dados do app (~/.local/share/$id), que nunca é tocada aqui.
target="$HOME/.local/opt/cadence"
entry="$data/applications/$id.desktop"
icon="$data/icons/hicolor/256x256/apps/$id.png"

if [[ "${1:-}" == "--remover" ]]; then
  rm -rf "$target"
  rm -f "$entry" "$icon"
  echo "Cadence removido. Seus dados continuam em $data/$id"
  exit 0
fi

defines=()
if [[ -f config/google.json ]]; then
  defines+=(--dart-define-from-file=config/google.json)
else
  echo "Sem config/google.json: o login com Google fica desligado."
fi
flutter build linux --release "${defines[@]}"

mkdir -p "$(dirname "$target")" "$(dirname "$entry")" "$(dirname "$icon")"
rm -rf "$target.novo"
cp -r build/linux/x64/release/bundle "$target.novo"
rm -rf "$target"
mv "$target.novo" "$target"
cp assets/branding/logo.png "$icon"
cat > "$entry" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Cadence
Comment=Tarefas, rotinas, agenda e Pomodoro
Exec="$target/my_cadence"
Icon=$id
StartupWMClass=$id
Categories=Office;ProjectManagement;
DESKTOP
command -v update-desktop-database >/dev/null && update-desktop-database "$(dirname "$entry")" || true
echo "Pronto: procure por Cadence no menu de aplicativos."
