#!/bin/bash
# Internal. Use session.sh to provide a fresh D-Bus and private directory.
set -euo pipefail
[[ $XDG_RUNTIME_DIR == /tmp/unity-cloud.???????? && $GNOME_KEYRING_CONTROL == "$XDG_RUNTIME_DIR/ctl" ]] || exit 2
cli=$1/cli/usr/bin/unity
python3 -c 'import secrets,sys; sys.stdout.write(secrets.token_urlsafe(48))' |
  env XDG_DATA_HOME="$XDG_RUNTIME_DIR/share" LD_LIBRARY_PATH="$1/store/usr/lib/x86_64-linux-gnu" \
    "$1/store/usr/bin/gnome-keyring-daemon" -d --unlock -c secrets --control-directory="$GNOME_KEYRING_CONTROL" >/dev/null
ready() {
  gdbus call --session --dest org.freedesktop.secrets --object-path /org/freedesktop/secrets \
    --method org.freedesktop.Secret.Service.ReadAlias default 2>/dev/null | grep -q '/collection/login'
}
for i in {1..20}; do
  if ready; then break; fi
  sleep .25
done
ready || { echo 'Secret Service unavailable.' >&2; exit 1; }
echo 'Private keyring ready.'
# CLI returns nonzero for signed-out/inactive, as well as for operational errors.
# Parse only known statuses. Keep the full JSON out of the terminal and logs.
status() {
  local result
  result=$("$cli" "$1" status --non-interactive --no-log-proxy --json 2>/dev/null || :)
  python3 -c '
import json,sys
try:
    d=json.load(sys.stdin)
    v=(d.get("data") or {}).get(sys.argv[1])
    codes=[e.get("code") for e in d.get("errors") or []]
    if v is True and not codes: print("yes")
    elif v is False and codes in ([],[sys.argv[2]]): print("no")
    else: raise ValueError
except Exception:
    sys.exit("Unknown CLI status. Check the desktop and storage permissions.")
' "$2" "$3" <<<"$result"
}
signed_in() { status auth loggedIn NOT_SIGNED_IN; }
licensed() { status license active LICENSE_NOT_ACTIVE; }
active=$(licensed)
echo "License active? $active"
if [[ $active == yes ]]; then exit 0; fi
signed=$(signed_in)
echo "Signed in to private store? $signed"
if [[ $2 == check ]]; then exit 0; fi
[[ $2 == login && $signed == no && -t 0 && -t 1 ]] || exit 2

signout() {
  if "$cli" auth logout --non-interactive --no-log-proxy >/dev/null 2>&1 && [[ $(signed_in) == no ]]; then
    echo 'Signed out.'
  else
    echo 'Sign-out unconfirmed. Check the CLI account separately.' >&2
    exit 1
  fi
}
echo 'USER ONLY. Press Enter to open Unity ID in Chromium. Any text cancels.'
IFS= read -r reply
[[ -z $reply ]] || exit 1
trap signout EXIT
trap 'exit 1' HUP INT TERM
if ! PATH="$XDG_RUNTIME_DIR/web:$PATH" BROWSER="$XDG_RUNTIME_DIR/web/xdg-open" XDG_CURRENT_DESKTOP=X-Generic \
    DESKTOP_SESSION=generic "$cli" auth login --no-log-proxy --no-color >/dev/null 2>&1; then
  echo 'Login did not finish. Check the browser permission screen and retry in a new session.'
  exit 1
fi
[[ $(signed_in) == yes ]] || { echo 'No stored sign-in.'; exit 1; }
echo 'Signed in.'
active=$(licensed)
if [[ $active == no ]]; then
  echo 'Unity Personal only. Review eligibility and both agreements yourself.'
  echo 'https://unity.com/products/unity-personal'
  echo 'https://unity.com/ja/legal/terms-of-service'
  echo 'https://unity.com/ja/legal/editor-terms-of-service/software'
  echo 'Only if eligible and you agree, type AGREE and press Enter to run'
  echo 'unity license activate --personal --accept-eula. Any other answer cancels.'
  IFS= read -r reply
  [[ $reply == AGREE ]] || exit 1
  "$cli" license activate --personal --accept-eula --no-log-proxy --json >/dev/null 2>&1 || :
fi
[[ $(licensed) == yes ]] || { echo 'License not active.'; exit 1; }
echo 'License active. Return control. Keep this terminal open during validation.'
echo 'After the Editor exits, press Enter here to sign out.'
IFS= read -r reply
