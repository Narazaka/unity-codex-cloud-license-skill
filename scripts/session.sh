#!/bin/bash
# check, login: start only in a terminal in the intended Linux desktop.
# remote: no terminal or browser needed here. The person approves on their own device. See remote.md.
set -euo pipefail
umask 077
if ! [[ $# == 2 && $2 =~ ^(check|login)$ || $# == 3 && $2 == remote && $3 == /* && -d $3 ]] ||
  [[ $1 != /* || ! -x $1/cli/usr/bin/unity || ! -x $1/store/usr/bin/gnome-keyring-daemon ]]; then
  echo 'Usage: bash session.sh /absolute/prepared/folder check|login' >&2
  echo '       bash session.sh /absolute/prepared/folder remote /absolute/state/folder' >&2
  exit 2
fi
if [[ $2 == login && ( ! -t 0 || ! -t 1 || -z ${DISPLAY:-} || ! -x /usr/bin/chromium ) ]]; then
  echo 'Login needs a desktop terminal and Chromium.' >&2
  exit 2
fi
export DO_NOT_TRACK=1 UNITY_NO_UPDATE_CHECK=1 UNITY_NO_CRASH_REPORT=1 UNITY_NO_BANNER=1
export NODE_EXTRA_CA_CERTS=/etc/ssl/certs/ca-certificates.crt
# Restore the normal desktop for the browser, even on a cold start.
export UNITY_DESKTOP_BUS=${DBUS_SESSION_BUS_ADDRESS-}
export UNITY_DESKTOP_RUNTIME=${XDG_RUNTIME_DIR-}
export UNITY_DESKTOP_KEYRING=${GNOME_KEYRING_CONTROL-}
export UNITY_DESKTOP_NAME=${XDG_CURRENT_DESKTOP-}
export UNITY_DESKTOP_SESSION=${DESKTOP_SESSION-}
export XDG_RUNTIME_DIR
XDG_RUNTIME_DIR=$(mktemp -d /tmp/unity-cloud.XXXXXXXX)
trap 'python3 -c "import shutil,sys; shutil.rmtree(sys.argv[1])" "$XDG_RUNTIME_DIR"' EXIT
export GNOME_KEYRING_CONTROL="$XDG_RUNTIME_DIR/ctl"
mkdir "$GNOME_KEYRING_CONTROL" "$XDG_RUNTIME_DIR/share" "$XDG_RUNTIME_DIR/web"
# Only change the URL opener for the CLI login process. Do not print the URL.
cat >"$XDG_RUNTIME_DIR/web/xdg-open" <<'OPEN'
#!/bin/sh
test "$#" = 1 || exit 2
unset DBUS_SESSION_BUS_ADDRESS XDG_RUNTIME_DIR GNOME_KEYRING_CONTROL XDG_CURRENT_DESKTOP DESKTOP_SESSION BROWSER
[ -z "$UNITY_DESKTOP_BUS" ] || export DBUS_SESSION_BUS_ADDRESS="$UNITY_DESKTOP_BUS"
[ -z "$UNITY_DESKTOP_RUNTIME" ] || export XDG_RUNTIME_DIR="$UNITY_DESKTOP_RUNTIME"
[ -z "$UNITY_DESKTOP_KEYRING" ] || export GNOME_KEYRING_CONTROL="$UNITY_DESKTOP_KEYRING"
[ -z "$UNITY_DESKTOP_NAME" ] || export XDG_CURRENT_DESKTOP="$UNITY_DESKTOP_NAME"
[ -z "$UNITY_DESKTOP_SESSION" ] || export DESKTOP_SESSION="$UNITY_DESKTOP_SESSION"
export PATH="${PATH#*:}"
case "$1" in
  https://services.api.unity.com/app-linking/*) exec /usr/bin/chromium "$1" >/dev/null 2>&1 ;;
  *) exit 2 ;;
esac
OPEN
chmod 700 "$XDG_RUNTIME_DIR/web/xdg-open"
dbus-run-session -- bash "$(dirname "$0")/private.sh" "$@"
