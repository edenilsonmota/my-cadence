#!/usr/bin/env bash
# Gera o .deb a partir do bundle já compilado.
#   build_deb.sh <versão> <bundle> <pasta de saída>
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
version="$1" bundle="$2" out="$3"
root="$(mktemp -d)"
trap 'rm -rf "$root"' EXIT
chmod 755 "$root"

"$here/stage.sh" "$bundle" "$root"
mkdir -p "$root/DEBIAN" "$out"
cat > "$root/DEBIAN/control" <<CONTROL
Package: cadence
Version: $version
Architecture: amd64
Maintainer: Nextinfor <noreply@github.com>
Installed-Size: $(du -sk "$root/usr" | cut -f1)
Depends: libc6 (>= 2.35), libstdc++6, libgtk-3-0, libayatana-appindicator3-1
Section: utils
Priority: optional
Homepage: https://github.com/edenilsonmota/my-cadence
Description: Tarefas, rotinas, agenda e Pomodoro
 Funciona sem internet e sem conta. Com a conta do Google, recebe as tarefas
 do celular.
CONTROL
dpkg-deb --build --root-owner-group -Zxz "$root" "$out/cadence-$version-linux-amd64.deb"
