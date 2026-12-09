# Bumps pkgs/openz/package.nix to the latest stable OpenZ release and pins
# both Linux tarball hashes.
# Run from the djOverlay repository root (the `update` app checks this).

file=pkgs/openz/package.nix
repo=playopenz/OpenZ

# Needs $newVersion and $sums (set below).
sriFor() {
  local name="OpenZ_${newVersion}_linux_EXPERIMENTAL_$1_of_2.tar.xz" hex
  hex=$(grep -E "^[0-9a-f]{64} +\*?$name\$" <<<"$sums" | cut -d' ' -f1 || true)
  if [[ -z "$hex" ]]; then
    echo "openz-update: $name not in RELEASE_SHA256.txt (asset layout changed?)" >&2
    exit 1
  fi
  # basenc --base16 wants upper-case hex.
  echo "sha256-$(tr a-f A-F <<<"$hex" | tr -d "\n" | basenc --base16 -d | base64 -w0)"
}

if [[ ! -f "$file" ]]; then
  echo "openz-update: $file not found; run from the djOverlay repository root" >&2
  exit 1
fi

# /releases/latest skips prereleases and drafts.
tag=$(curl -fsSL "https://api.github.com/repos/$repo/releases/latest" | jq -r .tag_name)
newVersion="${tag#v}"

oldVersion=$(sed -n 's/^  version = "\(.*\)";$/\1/p' "$file")
if [[ -z "$oldVersion" ]]; then
  echo "openz-update: no version line found in $file" >&2
  exit 1
fi
if [[ "$newVersion" == "$oldVersion" ]]; then
  echo "openz-update: already at $oldVersion"
  exit 0
fi

sums=$(curl -fsSL "https://github.com/$repo/releases/download/v$newVersion/RELEASE_SHA256.txt")

part1=$(sriFor part1)
part2=$(sriFor part2)

sed -i \
  -e "s|^  version = \"$oldVersion\";\$|  version = \"$newVersion\";|" \
  -e "/_part1_of_2\.tar\.xz\";\$/{n;s|hash = \".*\";|hash = \"$part1\";|}" \
  -e "/_part2_of_2\.tar\.xz\";\$/{n;s|hash = \".*\";|hash = \"$part2\";|}" \
  "$file"

if ! grep -qF "$part1" "$file" || ! grep -qF "$part2" "$file"; then
  echo "openz-update: failed to write hashes into $file" >&2
  exit 1
fi
echo "openz-update: $oldVersion -> $newVersion"
