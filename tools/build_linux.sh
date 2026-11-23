#!/bin/bash
# Rush of Power v0.3.4 - build the Linux / Batocera package.
#
#   tools/build_linux.sh
#
# Produces build/RushOfPower-v<version>-batocera.zip containing:
#   RushOfPower.sh                         (Batocera Ports launcher)
#   .data/RushOfPower/RushOfPower.x86_64   (the game, map data built in)
#   .data/RushOfPower/README.md, LICENSE.md, COPYING, RushOfPower-Manual.pdf and licenses/
#   images/RushOfPower-image.png, -thumb.png, -marquee.png (Batocera artwork)
#   manuals/RushOfPower-manual.pdf                        (Batocera manual)
#
# Needs Godot 4.7.1 and its Linux export template. If GODOT is not set, the
# script fetches both with tools/fetch_godot.py (about 100 MB download).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="$(cat "${ROOT}/VERSION")"
OUT="${ROOT}/build/RushOfPower"
GAMEDIR="${OUT}/.data/RushOfPower"

if [ -z "${GODOT:-}" ]; then
  GODOT="$(python3 "${ROOT}/tools/fetch_godot.py" | sed -n 's/^GODOT=//p')"
fi
echo "Using Godot: ${GODOT}"

echo "1/5 Rebuilding map and starting data"
if [ -n "${NE_SOURCE:-}" ]; then
  python3 "${ROOT}/tools/build_map.py" --source "${NE_SOURCE}"
else
  python3 "${ROOT}/tools/build_map.py"
fi
python3 "${ROOT}/tools/build_countries.py"

echo "2/5 Importing project"
"${GODOT}" --headless --path "${ROOT}/game" --import >/dev/null 2>&1 || true

echo "3/5 Running checks"
"${GODOT}" --headless --path "${ROOT}/game" --script res://tests/run_checks.gd
"${GODOT}" --headless --path "${ROOT}/game" --script res://tests/sim_checks.gd

echo "4/5 Exporting"
rm -rf "${OUT}"
mkdir -p "${GAMEDIR}"
"${GODOT}" --headless --path "${ROOT}/game" --export-release "Linux" "${GAMEDIR}/RushOfPower.x86_64"

echo "5/5 Packaging"
cp "${ROOT}/batocera/RushOfPower.sh" "${OUT}/RushOfPower.sh"
chmod +x "${OUT}/RushOfPower.sh" "${GAMEDIR}/RushOfPower.x86_64"
cp "${ROOT}/README.md" "${GAMEDIR}/README.md"
# v0.3.4: the licence (GPL for the code, all rights reserved for the rest)
cp "${ROOT}/LICENSE.md" "${ROOT}/COPYING" "${GAMEDIR}/"
# v0.3.1: the printable manual (rebuild it with tools/build_manual.py)
cp "${ROOT}/docs/manual/RushOfPower-Manual.pdf" "${GAMEDIR}/RushOfPower-Manual.pdf"
cp -r "${ROOT}/licenses" "${GAMEDIR}/licenses"
# v0.3.2: Batocera artwork and manual, in the folders EmulationStation uses
mkdir -p "${OUT}/images" "${OUT}/manuals"
cp "${ROOT}"/batocera/media/RushOfPower-*.png "${OUT}/images/"
cp "${ROOT}/docs/manual/RushOfPower-Manual.pdf" "${OUT}/manuals/RushOfPower-manual.pdf"
ZIP="${ROOT}/build/RushOfPower-v${VERSION}-batocera.zip"
rm -f "${ZIP}"
(cd "${OUT}" && zip -qr -9 "${ZIP}" RushOfPower.sh .data images manuals)
# v0.3.3: a checksum file next to the package (check with: sha256sum -c <file>.sha256)
(cd "$(dirname "${ZIP}")" && sha256sum "$(basename "${ZIP}")" > "$(basename "${ZIP}").sha256")
echo "Done: ${ZIP}"
