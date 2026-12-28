set -e
cd /home/user/gaming_spiel/spiel
godot --headless --path . --import >/dev/null 2>&1
godot --headless --path . --export-release Windows >/dev/null 2>&1
godot --headless --path . --export-release Linux export/StealTheEarth.x86_64 >/dev/null 2>&1
rm -rf /tmp/paket; mkdir -p "/tmp/paket/Steal the Earth Testversion 2"
D="/tmp/paket/Steal the Earth Testversion 2"
cp export/StealTheEarth.exe "$D/"
for f in ANLEITUNG LIZENZEN LIZENZEN-ENGINE; do sed 's/$/\r/' $f.txt > "$D/$f.txt"; done
mkdir -p "$D/fonts"; cp fonts/OFL-*.txt "$D/fonts/"
cd /tmp/paket && rm -f /tmp/Steal-the-Earth-Testversion-2.zip && zip -qr /tmp/Steal-the-Earth-Testversion-2.zip . 
ls -la /tmp/Steal-the-Earth-Testversion-2.zip
