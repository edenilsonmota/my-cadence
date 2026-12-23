#!/usr/bin/env bash
# Abre o Cadence instalado numa tela virtual e confere se ele fica de pé.
#   smoke.sh <foto.png>
set -euo pipefail
export HOME="$(mktemp -d)" LIBGL_ALWAYS_SOFTWARE=1 GDK_BACKEND=x11
unset XDG_DATA_HOME
photo="$(realpath -m "$1")"
# Pelo programa, que carrega os plugins (soltos, eles não se acham entre si).
missing="$(ldd /usr/lib/cadence/my_cadence | grep "not found" || true)"
if [ -n "$missing" ]; then
  echo "Faltam bibliotecas:"; echo "$missing"; exit 1
fi
export photo
xvfb-run -a -s "-screen 0 1280x800x24" dbus-run-session -- bash -c '
  cadence > "$HOME/log.txt" 2>&1 & pid=$!
  sleep 15
  kill -0 "$pid" || { echo "O app fechou sozinho"; cat "$HOME/log.txt"; exit 1; }
  import -window root "$photo"
  kill "$pid"
'
cat "$HOME/log.txt"
test -f "$HOME/.local/share/com.nextinfor.mycadence/my_cadence.sqlite"
if grep -i "unhandled exception" "$HOME/log.txt"; then exit 1; fi
echo "Abriu e criou o banco."
