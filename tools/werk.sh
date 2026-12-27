#!/usr/bin/env bash
# Werkzeugkasten für den Levelbau. Aufruf aus Git Bash: bash tools/werk.sh <befehl> ...
#   import                 neue class_name bekannt machen (mit Schloss, nie zwei zugleich)
#   lint [datei ...]       Skripte prüfen, ohne Angaben alle
#   bot gruppe ...         Testgruppen ohne Fenster, bis zu 4 zugleich; zeigt nur Auffälliges
#   bild gruppe ...        Testgruppen mit Fenster außerhalb des Bildschirms, Bilder nach shots/
#   tempo gruppe           Bildrate bei 1920x1080, allein (mit Schloss), außerhalb des Bildschirms
#   bogen ziel bild ...    bis zu 6 Bilder aus shots/ zu shots/ziel.png zusammensetzen
#   skript datei [args]    Godot-Skript ohne Fenster ausführen (tools/...)
#   backen bereich [name]  Modelle aus tools/baecker/modelle/<bereich>.cs nach models/becken/ backen (siehe tools/baecker/LIESMICH.md)
#   schau name ...         gebackene Modelle im Spiellicht nach shots/schau.png; bild=x wasser land=name kamera=x,y,z blick=x,y,z
#   klang <stück…>            Musik nach audio/becken/ rechnen; klang toene [name…]  Töne nach audio/klang/; klang liste  zeigt die Namen (siehe tools/klang/LIESMICH.md)
# ZEIT=150 davor: längeres Zeitlimit je Gruppe (sonst 95 s)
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
		$polite timeout "${ZEIT:-95}" "$G" --path . --log-file "$log/$g.godot.log" "$@" -- ${size:+--fenster=$size} --test --group="$g" --limit="$((${ZEIT:-95} - 10))" >"$log/$g.txt" 2>&1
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
	[ $r -eq 124 ] && echo "[$g] ABGEBROCHEN (${ZEIT:-95} s)"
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
bake() { # bereich, namen: Kern nur bei Änderung bauen (mit Schloss, je Stand ein eigener Ordner), dann backen und einlesen
	[ -z "$1" ] && { echo "Bereiche: stoffe $(ls tools/baecker/modelle/*.cs | xargs -n1 basename | sed 's/\.cs$//' | tr '\n' ' ')"; return 1; }
	export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
	local base; base="$(cygpath -m "$root")"
	local kern="$base/build/baecker/kern_$(cat tools/baecker/kern/*.cs tools/baecker/kern/kern.csproj | md5sum | cut -c1-10)"
	if [ ! -f "$kern/fertig" ]; then
		lock baecker 120 || return 1
		if [ ! -f "$kern/fertig" ]; then
			dotnet build tools/baecker/kern/kern.csproj -c Release -o "$kern" -p:BaseIntermediateOutputPath="$base/build/baecker/obj/" >"$log/baecker.txt" 2>&1 && touch "$kern/fertig"
		fi
		rmdir "$log/baecker.lock" 2>/dev/null; trap - EXIT
		[ -f "$kern/fertig" ] || { grep -E "error" "$log/baecker.txt" | sort -u | head -10; return 1; }
	fi
	timeout 170 dotnet "$kern/baecker.dll" "$base" "$@"
	local bad=$?
	mkdir -p build/leser models/becken
	[ -f build/leser/project.godot ] || printf 'config_version=5\n\n[application]\n\nconfig/name="Leser"\n' >build/leser/project.godot
	timeout 90 "$G" --headless --path build/leser --script "$base/tools/netze_einlesen.gd" -- "$base" "$1" 2>&1 | quiet
	return $bad
}

klang() { # [stück…] | toene [name…] | stimmen | liste: Werkstatt nur bei Änderung bauen, rechnen, einlesen
	case "$1" in musik|toene|liste|messe|stimmen) ;; "") set -- liste ;; *) set -- musik "$@" ;; esac
	export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
	local base; base="$(cygpath -m "$root")"
	export KLANG_ABLAGE="$base/build/klang/$$"
	local kern="$base/build/klang_kern/$(cat $(find tools/klang -name "*.cs" -not -path "*/obj/*" -not -path "*/bin/*" | sort) tools/klang/klang.csproj | md5sum | cut -c1-10)"
	if [ ! -f "$kern/fertig" ]; then
		rm -rf build/klang_kern/??????????
		dotnet build tools/klang/klang.csproj -c Release -o "$kern" -p:BaseIntermediateOutputPath="$base/build/klang_kern/obj/" >"$log/klang.txt" 2>&1 && touch "$kern/fertig"
		[ -f "$kern/fertig" ] || { grep -E "error" "$log/klang.txt" | sort -u | head -12; return 1; }
	fi
	timeout 170 dotnet "$kern/klang.dll" "$base" "$@"
	local bad=$?
	[ "$1" = musik ] || [ "$1" = toene ] || return $bad
	mkdir -p build/leser
	[ -f build/leser/project.godot ] || printf 'config_version=5\n\n[application]\n\nconfig/name="Leser"\n' >build/leser/project.godot
	timeout 60 "$G" --headless --path build/leser --script "$base/tools/klang_einlesen.gd" -- "$base" "$KLANG_ABLAGE" 2>&1 | quiet
	return $bad
}

cmd="$1"; shift
case "$cmd" in
	import) lock import 90 && timeout 90 "$G" --headless --path . --import 2>&1 | grep -E "ERROR|error" | head -20 ;;
	lint) timeout 90 "$G" --headless --path . --script tests/lint.gd -- "$@" 2>&1 | grep -E "SCRIPT ERROR|FAIL|LINT:|GDScript::reload|   at: |ERROR" | head -40
		# Innere Klassen dürfen nicht wie eine class_name heißen, sonst lädt die ganze Datei nicht
		comm -12 <(grep -rhoP "^class_name \K\w+" scripts tests --include=*.gd | sort -u) <(grep -rhoP "^\s*class \K\w+" scripts tests --include=*.gd | sort -u) | sed "s/^/DOPPELTER KLASSENNAME: /" ;;
	bot) many "${ZUGLEICH:-4}" --headless --fixed-fps 120 -- "$@" ;;
	bild) size=1600x900; many 2 --disable-vsync --fixed-fps 60 --resolution 1x1 --position 4000,4000 --audio-driver Dummy -- "$@" ;;
	voll) [ -n "$SICHTBAR" ] || { echo "voll öffnet ein Vollbild und stört beim Arbeiten: nur nach Absprache mit SICHTBAR=1"; exit 1; }; polite=""; lock tempo 240 && one "$1" --disable-vsync --fullscreen --resolution 1920x1080 --audio-driver Dummy; grep -E "FPS|ms" "$log/$1.txt" ;;
	tempo) polite=""; lock tempo 240 && size=1920x1080 && one "$1" --disable-vsync --resolution 1x1 --position 4000,4000 --audio-driver Dummy; grep -E "FPS|ms" "$log/$1.txt" ;;
	bogen) out="$1"; shift; powershell -ExecutionPolicy Bypass -File tools/contact.ps1 "$out.png" "$@"; echo "shots/$out.png" ;;
	skript) f="$1"; [ -f "$f" ] || { echo "skript: Datei fehlt ($f)"; exit 1; }; shift; timeout 300 "$G" --headless --path . --script "$f" -- "$@" 2>&1 | grep -v "^Godot\|^$" ;;
	backen) bake "$@" ;;
	klang) klang "$@" ;;
	schau) timeout 60 "$G" --path . --disable-vsync --resolution 1x1 --position 4000,4000 --audio-driver Dummy --script tools/schau.gd -- "$@" 2>&1 | quiet ;;
	*) sed -n '2,13p' "$0" ;;
esac
