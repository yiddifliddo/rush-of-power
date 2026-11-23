#!/bin/bash
# Rush of Power v0.3.4 - Batocera "Ports" launcher.
#
# Install (see README.md for the full steps):
#   /userdata/roms/ports/RushOfPower.sh                      <- this file
#   /userdata/roms/ports/.data/RushOfPower/RushOfPower.x86_64 <- the game
#   /userdata/roms/ports/images/RushOfPower-*.png            <- logo, icon, screenshot
#   /userdata/roms/ports/manuals/RushOfPower-manual.pdf      <- the manual
# Then in Batocera: Main Menu > Game Settings > Update Gamelists.
#
# Quit at any time with Hotkey (Select) + Start, or from the in-game menu.

DIR="$(dirname "$(readlink -f "$0")")"
GAMEDIR="${DIR}/.data/RushOfPower"
VERSION="0.3.4"

cd "${GAMEDIR}" || { echo "Rush of Power: game folder not found at ${GAMEDIR}"; exit 1; }
chmod +x ./RushOfPower.x86_64 2>/dev/null

# Keep settings (and, later, saved games) inside the game's own folder.
export XDG_DATA_HOME="${GAMEDIR}/userdata"
mkdir -p "${XDG_DATA_HOME}"

# v0.3.2: give the Ports list this game's logo, icon, screenshot and manual.
# EmulationStation only shows artwork that its game list names, so we send it this
# game's own entry through its local service (127.0.0.1:1234/addgames/ports), the
# way Batocera's Steam and Flatpak tools add their games. Only this entry is added or
# updated; the rest of the Ports list is left alone. It runs in the background, gives
# up after a few seconds, and is done once per version (marker in userdata/).
register_media() {
	local mark="${XDG_DATA_HOME}/.media-registered-v${VERSION}"
	local es="${RUSHOFPOWER_ES_URL:-http://127.0.0.1:1234}"
	[ -f "${mark}" ] && return 0
	command -v curl >/dev/null 2>&1 || return 0
	local esc_dir="${DIR//&/&amp;}"
	local xml="<?xml version=\"1.0\"?><gameList><game><path>${esc_dir}/RushOfPower.sh</path><name>Rush of Power</name>"
	xml+="<desc>Lead the United States, China or Russia from 1 January 2026 and win influence over 200 countries through trade, aid, alliances, arms and covert action. Every move can start a standoff, and a standoff can end in war.</desc>"
	xml+="<genre>Strategy</genre><players>1</players><releasedate>20260101T000000</releasedate>"
	local f
	for f in image thumb marquee; do
		if [ -f "${DIR}/images/RushOfPower-${f}.png" ]; then
			local tag="${f}"
			[ "${f}" = "thumb" ] && tag="thumbnail"
			xml+="<${tag}>${esc_dir}/images/RushOfPower-${f}.png</${tag}>"
		fi
	done
	[ -f "${DIR}/manuals/RushOfPower-manual.pdf" ] && xml+="<manual>${esc_dir}/manuals/RushOfPower-manual.pdf</manual>"
	xml+="</game></gameList>"
	local code
	code="$(curl -s -m 5 -o /dev/null -w '%{http_code}' -X POST -H 'Content-type: application/x-www-form-urlencoded' -H 'Accept: text/plain' \
		--data-binary "${xml}" "${es}/addgames/ports")"
	case "${code}" in
		200|201) touch "${mark}" ;;
	esac
}
register_media >/dev/null 2>&1 &

exec ./RushOfPower.x86_64 --fullscreen -- --batocera
