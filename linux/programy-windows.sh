#!/bin/sh
# Orbita – jakie programy były na Windowsie na tym komputerze (przed przejściem na Linuxa).
#   curl -fsSL https://webdroonix.github.io/orbita-wydania/linux/programy-windows.sh | sh
# Finds the Windows disk, mounts it READ-ONLY (udisks, like clicking it in Files) and lists
# the Start menu entries, installed program folders and Steam / Epic games. Nothing on the
# Windows disk is changed; a disk mounted here is unmounted again at the end.

zamontowane=""
WIN=""
for dev in $(lsblk -rpno NAME,FSTYPE 2>/dev/null | awk '$2=="ntfs" || $2=="ntfs3" {print $1}'); do
  mp=$(lsblk -rno MOUNTPOINT "$dev" | head -1)
  if [ -z "$mp" ]; then
    if udisksctl mount -b "$dev" -o ro >/dev/null 2>&1; then
      zamontowane="$zamontowane $dev"
      mp=$(lsblk -rno MOUNTPOINT "$dev" | head -1)
    fi
  fi
  [ -n "$mp" ] && [ -d "$mp/Windows/System32" ] && { WIN=$mp; break; }
done

if [ -z "$WIN" ]; then
  echo "Nie widzę dysku z Windowsem na tym komputerze."
  echo "Jeśli Windows jest na laptopie: tam otwórz PowerShell i wklej polecenie, które dał Ci Claude."
  for d in $zamontowane; do udisksctl unmount -b "$d" >/dev/null 2>&1; done
  exit 0
fi
echo "Windows: $WIN (tylko odczyt)"

pomin='(uninstall|odinstaluj|deinstal|readme|read me|help|pomoc|website|web site|homepage|license|licencja|manual|documentation|dokumentacja|changelog|release notes|support|wsparcie|faq|on the web|w sieci)'
systemowe='^(Common Files|Windows.*|Microsoft.*|Internet Explorer|Reference Assemblies|ModifiableWindowsApps|WindowsApps|WindowsPowerShell|dotnet|MSBuild|Uninstall Information|Package Cache|Temp|desktop\.ini|Intel|Realtek|NVIDIA Corporation|AMD|Dolby|Synaptics|ELAN|Killer Networking|Mozilla Maintenance Service|Windows Defender.*|Windows Mail|Windows Media Player|Windows NT|Windows Photo Viewer|Windows Portable Devices|Windows Security|Windows Sidebar)$'

echo "== Menu Start"
{
  find "$WIN/ProgramData/Microsoft/Windows/Start Menu/Programs" -iname '*.lnk' 2>/dev/null
  for u in "$WIN"/Users/*; do
    find "$u/AppData/Roaming/Microsoft/Windows/Start Menu/Programs" -iname '*.lnk' 2>/dev/null
  done
} | sed 's|.*/||; s|\.[lL][nN][kK]$||' | grep -viE "$pomin" \
  | grep -viE '^(Administrative Tools|Narzędzia administracyjne|Accessibility|Ułatwienia dostępu|System Tools|Narzędzia systemowe|Startup|Autostart|Windows PowerShell.*|Command Prompt|Wiersz polecenia|Control Panel|Panel sterowania|Run|Uruchom|File Explorer|Eksplorator plików|Task Manager|Menedżer zadań)$' \
  | sort -fu | tr '\n' ';' | sed 's/;$/\n/; s/;/ · /g'

echo "== Zainstalowane programy (foldery)"
{
  ls -1 "$WIN/Program Files" "$WIN/Program Files (x86)" 2>/dev/null
  for u in "$WIN"/Users/*; do ls -1 "$u/AppData/Local/Programs" 2>/dev/null; done
} | grep -v '^/' | grep -v ':$' | grep -v '^$' | grep -viE "$systemowe" | sort -fu | tr '\n' ';' | sed 's/;$/\n/; s/;/ · /g'

gry=$( { ls -1 "$WIN/Program Files (x86)/Steam/steamapps/common" 2>/dev/null
         for d in "$WIN"/*/SteamLibrary/steamapps/common "$WIN"/SteamLibrary/steamapps/common; do ls -1 "$d" 2>/dev/null; done
         ls -1 "$WIN/Program Files/Epic Games" 2>/dev/null; } | grep -viE '^(Steamworks Shared|DirectX|Launcher|SteamVR)$' | sort -fu | tr '\n' ';' | sed 's/;$//; s/;/ · /g')
[ -n "$gry" ] && { echo "== Gry (Steam / Epic)"; echo "$gry"; }

for d in $zamontowane; do udisksctl unmount -b "$d" >/dev/null 2>&1; done
echo
echo "Wklej to Claude'owi – dobierze odpowiedniki na Linuxa i da jedną komendę do zainstalowania."
