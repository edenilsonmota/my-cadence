#!/usr/bin/env bash
# Monta a árvore de arquivos do pacote (a mesma no .deb e no pacman).
#   stage.sh <bundle do flutter> <pasta de destino>
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
bundle="$1" root="$2" id=com.nextinfor.mycadence

install -d "$root/usr/lib/cadence" "$root/usr/bin"
cp -r "$bundle/." "$root/usr/lib/cadence/"
ln -s ../lib/cadence/my_cadence "$root/usr/bin/cadence"
install -Dm644 "$here/$id.desktop" "$root/usr/share/applications/$id.desktop"
install -Dm644 "$here/../../assets/branding/logo.png" \
  "$root/usr/share/icons/hicolor/256x256/apps/$id.png"
chmod -R u=rwX,go=rX "$root/usr"
