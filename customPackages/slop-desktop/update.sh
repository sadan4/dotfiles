#!/usr/bin/env nix-shell
#!nix-shell -i bash -p curl gnupg gawk gnused coreutils
#
# Point package.nix at the newest claude-desktop in Anthropic's apt repository.
# Hashes come from the signed index: pinned key -> Release -> Packages -> .deb.
# Usage: ./update.sh [path/to/package.nix]
set -euo pipefail

repo=https://downloads.claude.ai/claude-desktop/apt/stable
key_url=https://downloads.claude.ai/claude-desktop/key.asc
# Published at https://code.claude.com/docs/en/desktop-linux
fingerprint=31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE

package=${1:-$(dirname "${BASH_SOURCE[0]}")/default.nix}
[[ -w $package ]] || { echo "error: cannot write $package" >&2; exit 1; }

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export GNUPGHOME=$tmp/gnupg
mkdir -m 700 "$GNUPGHOME"

die() { echo "error: $*" >&2; exit 1; }
fetch() { curl -fsSL --retry 3 -o "$2" "$1"; }

# Succeed only for a good signature whose primary key is the pinned one.
verify() {
  local status
  status=$(gpg --batch --status-fd 1 "$@" 2>/dev/null) || return 1
  awk -v want="$fingerprint" \
    '$2 == "VALIDSIG" && $NF == want { ok = 1 } END { exit !ok }' <<<"$status"
}

fetch "$key_url" "$tmp/key.asc"
gpg --batch --quiet --import "$tmp/key.asc"

# Some releases have had an unusable InRelease next to a good Release.gpg.
release=$tmp/Release.verified
if ! { fetch "$repo/dists/stable/InRelease" "$tmp/InRelease" &&
  verify --output "$release" --decrypt "$tmp/InRelease"; }; then
  fetch "$repo/dists/stable/Release" "$tmp/Release"
  fetch "$repo/dists/stable/Release.gpg" "$tmp/Release.gpg"
  verify --verify "$tmp/Release.gpg" "$tmp/Release" ||
    die "no Release signature matches $fingerprint"
  cp "$tmp/Release" "$release"
fi

for arch in amd64 arm64; do
  index=main/binary-$arch/Packages
  fetch "$repo/dists/stable/$index" "$tmp/$arch"
  want=$(awk -v f="$index" \
    '/^[^ ]/ { s = ($1 == "SHA256:") } s && $3 == f { print $1; exit }' "$release")
  got=$(sha256sum "$tmp/$arch" | cut -d' ' -f1)
  [[ -n $want && $want == "$got" ]] || die "$index does not match the signed Release"

  # "version sha256" for every claude-desktop build
  awk '
    function emit() { if (p == "claude-desktop" && v && h) print v, h; p = v = h = "" }
    /^$/ { emit() }
    $1 == "Package:" { p = $2 }
    $1 == "Version:" { v = $2 }
    $1 == "SHA256:" { h = $2 }
    END { emit() }
  ' "$tmp/$arch" | sort -V >"$tmp/$arch.list"
done

# Newest version published for both architectures.
version=$(comm -12 <(cut -d' ' -f1 "$tmp/amd64.list" | sort -u) \
  <(cut -d' ' -f1 "$tmp/arm64.list" | sort -u) | sort -V | tail -n1)
[[ $version =~ ^[0-9]+(\.[0-9]+)+$ ]] || die "unexpected version '$version'"

old=$(sed -nE 's/^  version = "(.*)";$/\1/p' "$package")
[[ -n $old ]] || die "no version found in $package"
if [[ $old == "$version" ]]; then
  echo "claude-desktop is up to date ($version)"
  exit 0
fi

sri() {
  local hex
  hex=$(awk -v v="$version" '$1 == v { print $2; exit }' "$tmp/$1.list")
  [[ $hex =~ ^[0-9a-f]{64}$ ]] || die "bad SHA256 for $1"
  echo "sha256-$(basenc --base16 -d <<<"${hex^^}" | base64 -w0)"
}
amd64=$(sri amd64)
arm64=$(sri arm64)

sed -i -E \
  -e "s|^  version = \".*\";|  version = \"$version\";|" \
  -e "/debArch = \"amd64\"/,/hash = /s|hash = \".*\"|hash = \"$amd64\"|" \
  -e "/debArch = \"arm64\"/,/hash = /s|hash = \".*\"|hash = \"$arm64\"|" \
  "$package"
echo "claude-desktop: $old -> $version"
