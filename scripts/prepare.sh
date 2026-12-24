#!/bin/bash
# Debian 13 amd64. Extract only into a new directory outside the project.
set -euo pipefail
umask 077
[[ $# == 1 && $1 == /* && $(dpkg --print-architecture) == amd64 ]] || {
  echo 'Usage on Debian amd64: bash prepare.sh /absolute/new/folder' >&2
  exit 2
}
for cmd in curl dpkg-deb sha256sum dbus-run-session gdbus python3; do
  command -v "$cmd" >/dev/null
done
python3 -c "import ctypes; ctypes.CDLL('libsecret-1.so.0')"
mkdir -m 700 -- "$1"
cd -- "$1"
extract() {
  local url=$1 digest=$2 dest=$3
  curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' \
    --retry 2 --max-time 180 -o package.deb "$url"
  printf '%s  package.deb\n' "$digest" | sha256sum --check -
  dpkg-deb --extract package.deb "$dest"
  unlink package.deb
}
extract https://hub.unity3d.com/linux/repos/deb/pool/main/u/unity-cli/unity-cli_amd64/unity-cli_1.4.0_amd64.deb \
  f9469431a8c00c9407730e2f6561f842542bf0e2222331fe7ddeb301cd7420cc cli
deb=https://deb.debian.org/debian/pool/main/g
extract "$deb/gnome-keyring/gnome-keyring_48.0-1_amd64.deb" \
  efcfab150b9841aecfe5311e3987bfcba73ac7cbc72e157529f0f8cc6281f8ce store
extract "$deb/gcr/libgck-1-0_3.41.2-3_amd64.deb" \
  dd2d940427cf3215e8aa23647c2524d347597d72d723a292402d741936fe92f9 store
extract "$deb/gcr/libgcr-base-3-1_3.41.2-3_amd64.deb" \
  2025724cb3df76d020c61d07d77d674df1f7d502db939cde7bed9d45a3b12923 store
echo 'Unity CLI 1.4.0 and Secret Service extracted.'
