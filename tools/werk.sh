#!/usr/bin/env bash
# Werkzeugkasten für den Levelbau. Aufruf aus Git Bash: bash tools/werk.sh <befehl> ...
#   import                 neue class_name bekannt machen (mit Schloss, nie zwei zugleich)
#   lint [datei ...]       Skripte prüfen, ohne Angaben alle
#   bot gruppe ...         Testgruppen ohne Fenster, bis zu 4 zugleich; zeigt nur Auffälliges
#   bild gruppe ...        Testgruppen mit Fenster außerhalb des Bildschirms, Bilder nach shots/
#   tempo gruppe           Bildrate bei 1920x1080, allein (mit Schloss)
#   bogen ziel bild ...    bis zu 6 Bilder aus shots/ zu shots/ziel.png zusammensetzen
#   skript datei [args]    Godot-Skript ohne Fenster ausführen (tools/...)
# Volle Ausgabe eines Laufs: build/werk/<gruppe>.txt
root="$(cd "$(dirname "$0")/.." && pwd)"
G="$(ls -d "$LOCALAPPDATA"/Microsoft/WinGet/Packages/GodotEngine*/*_console.exe 2>/dev/null | tail -1)"
log="$root/build/werk"
lines="${ZEILEN:-30}" # ZEILEN=100 zeigt mehr
mkdir -p "$log"
cd "$root" || exit 1

lock() { # name, sekunden: wartet, bis das Schloss frei ist; ein altes Schloss (über 3 Minuten) zählt nicht
	local d="$log/$1.lock" i=0
	while ! mkdir "$d" 2>/dev/null; do
		if [ -n "$(find "$d" -maxdepth 0 -mmin +3 2>/dev/null)" ]; then rmdir "$d" 2>/dev/null; continue; fi
		i=$((i + 1)); [ $i -gt "$2" ] && { echo "Schloss $1 ist nach $2 s noch belegt"; return 1; }
		sleep 1
	done
	trap "rmdir '$d' 2>/dev/null" EXIT
}

quiet() { grep -v "^Godot\|^$\|\[ok\]\|^Vulkan\|GDScript backtrace" | cut -c1-600 | head -$lines; }

slot() { # wartet auf einen von 5 Plätzen, damit alle Helfer zusammen den Rechner nicht überlasten
	local i
	while true; do
		for i in 1 2 3 4 5; do
			local d="$log/platz$i.lock"
			[ -d "$d" ] && [ -n "$(find "$d" -maxdepth 0 -mmin +3 2>/dev/null)" ] && rmdir "$d" 2>/dev/null
			if mkdir "$d" 2>/dev/null; then echo "$d"; return; fi
		done
		sleep 0.5
	done
}

one() { # gruppe, godot-angaben ...
	local g="$1"; shift
	local r try place broken file was
	for try in 1 2 3; do
		place="$(slot)"
		$polite timeout 95 "$G" --path . --log-file "$log/$g.godot.log" "$@" -- --test --group="$g" >"$log/$g.txt" 2>&1
		r=$?
		rmdir "$place" 2>/dev/null
		# Speichert gerade jemand anderes eine halbfertige Datei, kurz warten und noch einmal
		broken="$(grep -m1 -A3 "SCRIPT ERROR: Parse Error" "$log/$g.txt" | grep -om1 "res://[^)]*")"
		[ -z "$broken" ] && break
		case "$broken" in *a${g:1:2}_*|*/t${g:1:2}.gd*) break ;; esac
		[ $try -eq 3 ] && break
		echo "[$g] $broken läuft gerade nicht (Datei in Arbeit?), neuer Versuch"
		file="${broken#res://}"; file="${file%%:*}"; was="$(stat -c %Y "$file" 2>/dev/null)"
		for i in $(seq 25); do sleep 1; [ "$(stat -c %Y "$file" 2>/dev/null)" != "$was" ] && { sleep 2; break; }; done
	done
	quiet <"$log/$g.txt" | sed "s/^/[$g] /"
	[ $r -eq 124 ] && echo "[$g] ABGEBROCHEN (95 s)"
	return $r
}

many() { # höchstzahl, godot-angaben, --, gruppen
	local most="$1"; shift
	local a=()
	while [ "$1" != "--" ]; do a+=("$1"); shift; done; shift
	local bad=0
	for g in "$@"; do
		while [ "$(jobs -rp | wc -l)" -ge "$most" ]; do sleep 0.2; done
		one "$g" "${a[@]}" &
	done
	wait
}

polite="nice -n 8" # das Spiel des Benutzers geht vor
cmd="$1"; shift
case "$cmd" in
	import) lock import 90 && timeout 90 "$G" --headless --path . --import 2>&1 | grep -E "ERROR|error" | head -20 ;;
	lint) timeout 90 "$G" --headless --path . --script tests/lint.gd -- "$@" 2>&1 | grep -E "SCRIPT ERROR|FAIL|LINT:|GDScript::reload|   at: |ERROR" | head -40 ;;
	bot) many 4 --headless --fixed-fps 120 -- "$@" ;;
	bild) many 2 --disable-vsync --fixed-fps 60 --resolution 1600x900 --position 4000,4000 --audio-driver Dummy -- "$@" ;;
	tempo) polite=""; lock tempo 240 && one "$1" --disable-vsync --resolution 1920x1080 --position 0,0 --audio-driver Dummy; grep -E "FPS|ms" "$log/$1.txt" ;;
	bogen) out="$1"; shift; powershell -ExecutionPolicy Bypass -File tools/contact.ps1 "$out.png" "$@"; echo "shots/$out.png" ;;
	skript) f="$1"; shift; timeout 300 "$G" --headless --path . --script "$f" -- "$@" 2>&1 | grep -v "^Godot\|^$" ;;
	*) sed -n '2,11p' "$0" ;;
esac
