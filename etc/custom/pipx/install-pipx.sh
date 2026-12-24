#!/bin/bash
set -o pipefail

: ${SUDO:=sudo}; [ $EUID -eq 0 ] && SUDO=''
[ -n "$SUDO" -a -n "$DEBUG" ] && SUDO="debugcommand --for sudo -- $SUDO"

printUsage()
{
    cat <<HELPTEXT
Install the pipx Python package manager and let pipx manage its own installation
so "pipx upgrade pipx" keeps it current and you avoid distro packages that ship
older versions. Bootstrap is done via a throwaway virtual environment.
Cp. https://pipx.pypa.io/stable/how-to/install-pipx.html#self-managed-pipx
HELPTEXT
    echo
    printf 'Usage: %q %s\n' "$(basename "$1")" '[--check] [-?|-h|--help]'
}

hasPipx()
{
    which pipx >/dev/null 2>&1
}
hasNativePipx()
{
    pip3-list-installed-by-pip \
	| grep --quiet --fixed-strings --line-regexp 'pipx'
}

case "$1" in
    --help|-h|-\?)	shift; printUsage "$0"; exit 0;;
    --check)		shift; hasPipx && ! hasNativePipx; exit $?;;
    -*)			{ echo "ERROR: Unknown option \"$1\"!"; echo; printUsage "$0"; } >&2; exit 2;;
esac
if [ $# -ne 0 ]; then
    printUsage "$0" >&2
    exit 2
fi

if hasPipx; then
    hasNativePipx || exit 99

    echo 'Note: pipx has been globally installed via pip3. Uninstalling that to switch to the self-managed pipx installation.'
    $SUDO pip3 uninstall --break-system-packages pipx || exit $?

    for packageName in pipx argcomplete filelock
    do
	[ "$packageName" = pipx ] \
	    && what='itself:' \
	    || what='dependency'
	pip3-updates-available --no-ignore "$packageName" \
	    && printf 'Unignored pipx %s %s.\n' "$what" "$packageName"
    done
fi

bootstrapDirspec="$(mktemp --directory --tmpdir "$(basename -- "$0")-XXXXXX" 2>/dev/null || { dirspec="${TMPDIR:-/tmp}/$(basename -- "$0").$$$RANDOM"; mkdir --parents -- "$dirspec" && printf %s "$dirspec"; })" || exit 3
trap '${DEBUG:+debugcommand --module cleanup --} rm -rf -- "$bootstrapDirspec" 2>/dev/null' EXIT

set -e
python3 -m venv "$bootstrapDirspec"
"${bootstrapDirspec}/bin/pip" install pipx
$SUDO "${bootstrapDirspec}/bin/pipx" install --global pipx
