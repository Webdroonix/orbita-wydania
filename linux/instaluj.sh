#!/bin/sh
# Orbita — instalator na Linuxa. © 2026 Webdroonix
# Sam rozpoznaje dystrybucję i instaluje właściwą paczkę:
#   curl -fsSL https://webdroonix.github.io/orbita-wydania/linux/instaluj.sh | sh
# Odinstalowanie: ten sam skrypt z "usun" na końcu:  ... | sh -s usun
set -e
URL=https://webdroonix.github.io/orbita-wydania/linux
APPID=pl.webdroonix.orbita

if [ "$(uname -m)" != x86_64 ]; then
  echo "Orbita na Linuxa jest na razie tylko dla komputerów x86_64 (ten ma $(uname -m))."
  exit 1
fi
command -v curl >/dev/null 2>&1 || { echo "Potrzebny jest program curl."; exit 1; }

ID=""; ID_LIKE=""
[ -r /etc/os-release ] && . /etc/os-release
RODZINA=" $ID $ID_LIKE "
SUDO=""
[ "$(id -u)" -eq 0 ] || SUDO=sudo
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
pobierz() { echo "Pobieram $1…"; curl -fL --progress-bar "$URL/$1" -o "$TMP/$1"; }

# rodzina dystrybucji: deb / rpm-dnf / rpm-zypper / arch / reszta (AppImage)
case "$RODZINA" in
  *" debian "*|*" ubuntu "*) R=deb ;;
  *" suse "*|*" opensuse "*|*" opensuse-tumbleweed "*|*" opensuse-leap "*) R=zypper ;;
  *" fedora "*|*" rhel "*|*" centos "*) R=dnf ;;
  *" arch "*) R=arch ;;
  *) R=appimage ;;
esac

if [ "${1:-}" = usun ]; then
  case $R in
    deb) $SUDO apt-get remove -y orbita ;;
    dnf) $SUDO dnf remove -y orbita ;;
    zypper) $SUDO zypper --non-interactive remove orbita ;;
    arch) $SUDO pacman -R --noconfirm orbita ;;
    *) rm -f "$HOME/.local/bin/Orbita.AppImage" "$HOME/.local/share/applications/$APPID.desktop" \
         "$HOME/.local/share/icons/hicolor/256x256/apps/$APPID.png" ;;
  esac
  echo "Orbita odinstalowana. Ustawienia zostają w ~/.local/share/$APPID (usuń ręcznie, jeśli chcesz)."
  exit 0
fi

echo "System: ${PRETTY_NAME:-nieznany} → instaluję jako: $R"
case $R in
  deb)
    pobierz orbita_amd64.deb
    $SUDO apt-get update -qq || true
    $SUDO apt-get install -y "$TMP/orbita_amd64.deb" ;;
  dnf)
    pobierz orbita.x86_64.rpm
    $SUDO dnf install -y "$TMP/orbita.x86_64.rpm" ;;
  zypper)
    pobierz orbita.x86_64.rpm
    $SUDO zypper --non-interactive install --allow-unsigned-rpm "$TMP/orbita.x86_64.rpm" ;;
  arch)
    pobierz orbita-x86_64.pkg.tar.zst
    $SUDO pacman -U --noconfirm --needed "$TMP/orbita-x86_64.pkg.tar.zst" ;;
  *)
    # każda inna dystrybucja: AppImage w katalogu domowym (bez sudo), sam się aktualizuje
    mkdir -p "$HOME/.local/bin" "$HOME/.local/share/applications" "$HOME/.local/share/icons/hicolor/256x256/apps"
    pobierz Orbita-x86_64.AppImage
    install -m 755 "$TMP/Orbita-x86_64.AppImage" "$HOME/.local/bin/Orbita.AppImage"
    pobierz orbita.png
    install -m 644 "$TMP/orbita.png" "$HOME/.local/share/icons/hicolor/256x256/apps/$APPID.png"
    cat > "$HOME/.local/share/applications/$APPID.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Orbita
Comment=Home Assistant, Stream Deck, Zofia i komputery w jednym miejscu
Exec=$HOME/.local/bin/Orbita.AppImage
Icon=$APPID
Terminal=false
Categories=Utility;Network;
StartupWMClass=$APPID
EOF
    command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database -q "$HOME/.local/share/applications" || true
    if ! command -v fusermount3 >/dev/null 2>&1 && ! command -v fusermount >/dev/null 2>&1; then
      echo "Uwaga: brak FUSE — jeśli Orbita się nie uruchomi, doinstaluj pakiet fuse3 (albo fuse)."
    fi
    echo "Uruchamianie z terminala: ~/.local/bin/Orbita.AppImage" ;;
esac
echo
echo "Gotowe! Orbita jest w menu aplikacji."
[ "$R" = appimage ] || echo "Z terminala: orbita"
