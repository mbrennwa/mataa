#!/usr/bin/env bash
#
# MATAA installer (issue #98): installs the system packages (Octave, Octave
# packages, git, build dependencies), gets or updates MATAA, and hands over to
# mataa_install in Octave (PlayRec, Octave search path, audio devices,
# self-test).
#
# Download it first, read it, then run it:
#   curl -O https://raw.githubusercontent.com/mbrennwa/mataa/main/install.sh
#   less install.sh
#   bash install.sh
#
# Run "bash install.sh --help" for the options.
#
# The system packages are installed with apt (Debian, Ubuntu and derivatives).
# On other systems, install them yourself; the script checks for them and
# tells you what is missing.
#
# This file is part of MATAA.
#
# MATAA is free software; you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation; either version 3 of the License, or
# (at your option) any later version.
#
# MATAA is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with MATAA. If not, see <https://www.gnu.org/licenses/>.
#
# Copyright (C) 2026 Matthias S. Brennwald.
# Further information: https://mbrennwa.github.io/mataa
# SPDX-License-Identifier: GPL-3.0-or-later

set -euo pipefail

MATAA_URL="https://github.com/mbrennwa/mataa"
DOCS_URL="https://mataa.readthedocs.io/en/latest/manual/installation.html"

YES=0
UPDATE=1
SELFTEST=0
MATAA_DIR=""
PLAYREC_DIR=""
INPUT_DEVICE=""
OUTPUT_DEVICE=""

usage () {
	cat <<EOF
Usage: bash install.sh [options]

Installs MATAA: system packages (apt), MATAA (git clone or git pull), then
PlayRec, the Octave search path (~/.octaverc), the audio devices and the
self-test (mataa_install in Octave). Running it again updates the installation.

Options:
  --yes                 don't ask, use the defaults (non-interactive)
  --mataa-dir DIR       MATAA folder (default: the MATAA clone this script is
                        in, otherwise ~/mataa)
  --playrec-dir DIR     PlayRec folder (default: ~/playrec, or the PlayRec
                        that is already on the Octave search path)
  --input-device NAME   audio input device (default: ask; with --yes: keep)
  --output-device NAME  audio output device (as --input-device)
  --selftest            run the self-test with --yes (needs a loopback cable)
  --no-update           no network access: no apt, git clone/pull or download
  -h, --help            show this help

Manual installation: $DOCS_URL
EOF
}

# ---------------------------------------------------------------------------
# helpers

STEP=""
info () { printf '%s\n' "$*"; }
step () { STEP="$1"; printf '\n=== %s ===\n' "$1"; }
die () {
	printf '\nMATAA installer FAILED' >&2
	[ -n "$STEP" ] && printf ' in step "%s"' "$STEP" >&2
	printf ': %s\nSee %s%s\n' "$1" "$DOCS_URL" "${2:-}" >&2
	exit 1
}

ask_yes_no () { # ask_yes_no "question" default(y/n)
	local q="$1" def="$2" a
	if [ "$YES" = 1 ]; then
		[ "$def" = y ]
		return
	fi
	while true; do
		if [ "$def" = y ]; then
			read -r -p "$q [Y/n]: " a </dev/tty || exit 1
		else
			read -r -p "$q [y/N]: " a </dev/tty || exit 1
		fi
		case "${a:-$def}" in
			[yY]|[yY][eE][sS]) return 0 ;;
			[nN]|[nN][oO]) return 1 ;;
		esac
	done
}

ask_string () { # ask_string "question" default -> stdout
	local q="$1" def="$2" a
	if [ "$YES" = 1 ]; then
		printf '%s' "$def"
		return
	fi
	read -r -p "$q [$def]: " a </dev/tty || exit 1
	printf '%s' "${a:-$def}"
}

octave_quote () { # string as an Octave single-quoted string
	printf "'%s'" "${1//\'/\'\'}"
}

expand_tilde () {
	case "$1" in
		"~") printf '%s' "$HOME" ;;
		"~/"*) printf '%s' "$HOME/${1#\~/}" ;;
		*) printf '%s' "$1" ;;
	esac
}

# ---------------------------------------------------------------------------
# options

while [ $# -gt 0 ]; do
	case "$1" in
		--yes|-y) YES=1 ;;
		--no-update) UPDATE=0 ;;
		--selftest) SELFTEST=1 ;;
		--mataa-dir) MATAA_DIR="${2:?--mataa-dir needs a folder}"; shift ;;
		--playrec-dir) PLAYREC_DIR="${2:?--playrec-dir needs a folder}"; shift ;;
		--input-device) INPUT_DEVICE="${2:?--input-device needs a name}"; shift ;;
		--output-device) OUTPUT_DEVICE="${2:?--output-device needs a name}"; shift ;;
		-h|--help) usage; exit 0 ;;
		*) printf 'Unknown option: %s\n\n' "$1" >&2; usage >&2; exit 2 ;;
	esac
	shift
done

if [ "$YES" = 0 ] && ! { : </dev/tty; } 2>/dev/null; then
	die "no terminal to ask questions. Use --yes for a non-interactive installation."
fi

if [ "$(id -u)" = 0 ]; then
	info "You are running the installer as root. MATAA would be set up for root (~/.octaverc and settings of root)."
	info "Run it as your normal user instead; it uses sudo for the system packages."
	ask_yes_no "Continue as root anyway?" n || exit 1
	SUDO=""
else
	SUDO="sudo"
fi

info "MATAA installer"

# ---------------------------------------------------------------------------
step "System packages"

if command -v apt-get >/dev/null 2>&1 && command -v dpkg-query >/dev/null 2>&1; then
	# development package of Octave (octave-dev on current releases, e.g. Ubuntu 22.04 already has it; liboctave-dev on older ones):
	OCTAVE_DEV=octave-dev
	if ! apt-cache show octave-dev >/dev/null 2>&1 && apt-cache show liboctave-dev >/dev/null 2>&1; then
		OCTAVE_DEV=liboctave-dev
	fi
	PACKAGES="octave octave-signal git $OCTAVE_DEV libasound2-dev"
	OPTIONAL="octave-instrument-control" # only needed for turntables
	installed () { [ "$(dpkg-query -W -f='${Status}' "$1" 2>/dev/null)" = "install ok installed" ]; }
	MISSING=""
	MISSING_REQUIRED=""
	for p in $PACKAGES; do
		installed "$p" || { MISSING="$MISSING $p"; MISSING_REQUIRED="$MISSING_REQUIRED $p"; }
	done
	for p in $OPTIONAL; do
		installed "$p" || MISSING="$MISSING $p"
	done
	if [ -z "$MISSING" ]; then
		info "All packages are installed:$(printf ' %s' $PACKAGES $OPTIONAL)"
	elif [ "$UPDATE" = 0 ]; then
		[ -z "$MISSING_REQUIRED" ] || die "these packages are missing:$MISSING_REQUIRED (--no-update: not installed)." "#octave"
		info "Optional packages not installed (--no-update):$MISSING"
	else
		info "These packages are missing:$MISSING"
		if ! ask_yes_no "Install them with: $SUDO apt-get install$MISSING ?" y; then
			[ -z "$MISSING_REQUIRED" ] || die "packages not installed:$MISSING_REQUIRED" "#octave"
			MISSING="" # only optional packages: continue without them
		fi
	fi
	if [ -n "$MISSING" ] && [ "$UPDATE" = 1 ]; then
		# check sudo first (password), so that a sudo failure is not reported as an apt-get failure:
		if [ -n "$SUDO" ] && ! sudo -v; then
			[ -z "$MISSING_REQUIRED" ] || die "sudo failed (wrong password, sudo not installed, or this user may not use sudo). Install the packages as an administrator: apt-get install$MISSING, then run the installer again." "#octave"
			info "sudo failed, the optional packages are not installed:$MISSING (install them later as an administrator: apt-get install$MISSING)."
			MISSING="" # only optional packages: continue without them
		fi
	fi
	if [ -n "$MISSING" ] && [ "$UPDATE" = 1 ]; then
		$SUDO apt-get update || die "apt-get update failed." "#octave"
		# the package lists may have been empty or old when OCTAVE_DEV was chosen above: check again
		if [ "$OCTAVE_DEV" = octave-dev ] && ! apt-cache show octave-dev >/dev/null 2>&1 && apt-cache show liboctave-dev >/dev/null 2>&1; then
			MISSING="${MISSING/octave-dev/liboctave-dev}"
			info "This release has liboctave-dev instead of octave-dev."
		fi
		# shellcheck disable=SC2086
		$SUDO apt-get install -y $MISSING || die "apt-get install failed." "#octave"
	fi
else
	info "No apt on this system: the packages are not installed automatically. Checking what is there..."
	NOTFOUND=""
	for c in octave git mkoctfile; do
		command -v "$c" >/dev/null 2>&1 || NOTFOUND="$NOTFOUND $c"
	done
	if [ -n "$NOTFOUND" ]; then
		die "not found:$NOTFOUND. Please install Octave (with its development files, for mkoctfile), git, the Octave packages signal and instrument-control, and the ALSA development files with the package manager of your system, then run the installer again." "#octave"
	fi
	info "octave, git and mkoctfile found. The Octave packages and the ALSA development files are not checked here."
fi

command -v octave >/dev/null 2>&1 || die "octave not found after installing the packages." "#octave"
info "$(octave --version 2>/dev/null | head -n 1)"

# ---------------------------------------------------------------------------
step "MATAA"

# folder of this script; none if the script comes from a pipe ('curl ... | bash': BASH_SOURCE is not set, which 'set -u' would report as an error):
SCRIPT_SRC="${BASH_SOURCE[0]:-}"
SCRIPT_DIR=""
if [ -n "$SCRIPT_SRC" ] && [ -f "$SCRIPT_SRC" ]; then
	SCRIPT_DIR="$(cd "$(dirname "$SCRIPT_SRC")" 2>/dev/null && pwd || true)"
fi
if [ -z "$MATAA_DIR" ]; then
	if [ -n "$SCRIPT_DIR" ] && [ -f "$SCRIPT_DIR/mataa_install.m" ] && [ -d "$SCRIPT_DIR/mataa_tools" ]; then
		MATAA_DIR="$SCRIPT_DIR" # the script is in a MATAA folder: use it
		info "Using the MATAA folder this script is in: $MATAA_DIR"
	else
		# a MATAA that is already on the Octave search path (e.g. from ~/.octaverc), otherwise ~/mataa:
		DEFAULT_DIR="$HOME/mataa"
		FOUND="$(octave --no-gui --quiet --eval "p = which ('mataa_path'); if ~isempty (p), printf ('MATAA_DIR=%s\n', fileparts (fileparts (p))); end" </dev/null 2>/dev/null | sed -n 's/^MATAA_DIR=//p' | tail -n 1 || true)"
		if [ -n "$FOUND" ] && [ -d "$FOUND/mataa_tools" ]; then
			info "Octave already uses MATAA in $FOUND."
			DEFAULT_DIR="$FOUND"
		fi
		MATAA_DIR="$(ask_string "MATAA folder" "$DEFAULT_DIR")"
	fi
fi
MATAA_DIR="$(expand_tilde "$MATAA_DIR")"

if [ ! -e "$MATAA_DIR" ]; then
	[ "$UPDATE" = 1 ] || die "$MATAA_DIR does not exist (--no-update: not cloned)." "#getting-mataa"
	info "Cloning MATAA to $MATAA_DIR..."
	git clone "$MATAA_URL" "$MATAA_DIR" || die "git clone of MATAA failed." "#getting-mataa"
elif [ -d "$MATAA_DIR/mataa_tools" ]; then
	if [ -d "$MATAA_DIR/.git" ] && [ "$UPDATE" = 1 ]; then
		info "Updating MATAA in $MATAA_DIR (git pull)..."
		if ! git -C "$MATAA_DIR" pull --ff-only; then
			info "WARNING: git pull of MATAA failed (local changes, or not on a branch that tracks GitHub?). Continuing with the MATAA version that is there."
		fi
	else
		info "Using MATAA in $MATAA_DIR (not updated)."
	fi
	[ -f "$MATAA_DIR/mataa_install.m" ] || die "$MATAA_DIR contains an old MATAA version without mataa_install.m. Update it (git pull), or choose another folder with --mataa-dir." "#getting-mataa"
else
	die "$MATAA_DIR exists but is not a MATAA folder. Choose another folder with --mataa-dir." "#getting-mataa"
fi

# ---------------------------------------------------------------------------
step "Octave part (mataa_install)"

ARGS=""
[ "$YES" = 1 ] && ARGS="'noninteractive'"
add_arg () { ARGS="${ARGS:+$ARGS, }$1"; }
[ -n "$PLAYREC_DIR" ] && add_arg "'playrec_path', $(octave_quote "$(expand_tilde "$PLAYREC_DIR")")"
[ "$UPDATE" = 0 ] && add_arg "'update', 0"
[ -n "$INPUT_DEVICE" ] && add_arg "'input_device', $(octave_quote "$INPUT_DEVICE")"
[ -n "$OUTPUT_DEVICE" ] && add_arg "'output_device', $(octave_quote "$OUTPUT_DEVICE")"
if [ "$YES" = 1 ] && [ "$SELFTEST" = 1 ]; then
	add_arg "'steps', {'packages', 'playrec', 'octaverc', 'devices', 'selftest'}"
fi

CMD="addpath ($(octave_quote "$MATAA_DIR")); mataa_install ($ARGS);"
info "octave --no-gui --eval \"$CMD\""
if [ "$YES" = 1 ]; then
	octave --no-gui --quiet --eval "$CMD" </dev/null || die "mataa_install reported failed steps (see above)."
else
	octave --no-gui --quiet --eval "$CMD" </dev/tty || die "mataa_install reported failed steps (see above)."
fi

info ""
info "MATAA is installed in $MATAA_DIR."
