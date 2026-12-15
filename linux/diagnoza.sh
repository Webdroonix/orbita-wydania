#!/bin/sh
# Orbita – diagnoza na Linuxie: dlaczego Orbita się nie otwiera.
#   curl -fsSL https://webdroonix.github.io/orbita-wydania/linux/diagnoza.sh | sh
# Shows the system, what was logged when Orbita was started from the menu, closes a stuck
# copy and starts Orbita three ways for 12 s each (normal, X11, software rendering).
# Nothing is installed or changed.

echo "== system"
[ -r /etc/os-release ] && . /etc/os-release
echo "${PRETTY_NAME:-?} · sesja: ${XDG_SESSION_TYPE:-?} · pulpit: ${XDG_CURRENT_DESKTOP:-?}"
k=""
for m in nvidia nvidia_drm amdgpu radeon i915 xe nouveau; do [ -d "/sys/module/$m" ] && k="$k $m"; done
echo "sterownik grafiki:${k:- ?}"
[ -r /sys/module/nvidia_drm/parameters/modeset ] && echo "nvidia_drm.modeset=$(cat /sys/module/nvidia_drm/parameters/modeset)"
echo "glibc: $(ldd --version 2>/dev/null | head -1 | grep -o '[0-9.]*$')"

echo "== Orbita"
B=""
for c in "$(command -v orbita 2>/dev/null)" /opt/orbita/orbita "$HOME/.local/bin/orbita" "$HOME/orbita/orbita"; do
  [ -n "$c" ] && [ -x "$c" ] && { B=$(readlink -f "$c"); break; }
done
[ -z "$B" ] && for c in "$HOME"/Applications/Orbita*.AppImage "$HOME"/.local/bin/Orbita*.AppImage; do [ -x "$c" ] && B=$c; done
if [ -z "$B" ]; then echo "Orbita nie jest zainstalowana (nie ma polecenia orbita)."; exit 1; fi
echo "plik: $B"
(pacman -Q orbita || dpkg-query -W orbita || rpm -q orbita) 2>/dev/null | head -1
case "$B" in
  *.AppImage) ;;
  *) brak=$(ldd "$B" "$(dirname "$B")"/lib/*.so* 2>/dev/null | grep 'not found' | sort -u)
     [ -n "$brak" ] && { echo "BRAKUJĄCE BIBLIOTEKI:"; echo "$brak"; } ;;
esac

echo "== co się działo przy otwieraniu z menu"
journalctl --user -b --no-pager -o cat 2>/dev/null | grep -iE 'orbita|flutter' | grep -v diagnoza | tail -12
command -v coredumpctl >/dev/null && coredumpctl --no-pager list 2>/dev/null | grep -i orbita | tail -3

n=$(pgrep -f "$B" | wc -l)
if [ "$n" -gt 0 ]; then
  echo "działała już (niewidoczna?) kopia Orbity: $n – zamykam ją"
  pkill -f "$B"; sleep 1; pkill -9 -f "$B" 2>/dev/null
fi

proba() {  # opis, zmienne…
  o=$1; shift
  echo "== próba: $o (12 s – patrz, czy pokazuje się okno)"
  env "$@" timeout 12 "$B" > /tmp/orbita-proba.log 2>&1
  r=$?
  if [ $r -eq 124 ]; then echo "→ działała przez 12 s"; else echo "→ zamknęła się sama, kod $r"; fi
  grep -v '^[[:space:]]*$' /tmp/orbita-proba.log | tail -8
  sleep 1
}
proba "normalnie" ORBITA_DIAGNOZA=1
proba "przez X11 (XWayland)" GDK_BACKEND=x11
proba "renderowanie programowe" LIBGL_ALWAYS_SOFTWARE=1 __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json
echo
echo "Wklej to wszystko Claude'owi i napisz, w której próbie (1, 2 czy 3) pokazało się okno Orbity."
