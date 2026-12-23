# Bumps pkgs/openz/package.nix to the newest stable OpenZ release that has a
# Linux build, and pins the hashes of all its parts.
# Run from the djOverlay repository root (the `update` app checks this).

file=pkgs/openz/package.nix
repo=playopenz/OpenZ

die() {
  echo "openz-update: $*" >&2
  exit 1
}

[[ -f "$file" ]] || die "$file not found; run from the djOverlay repository root"

oldVersion=$(sed -n 's/^  version = "\(.*\)";$/\1/p' "$file")
[[ -n "$oldVersion" ]] || die "no version line found in $file"

# Not /releases/latest: some releases are for Windows only (1.7.1).
auth=()
if [[ -n "${GITHUB_TOKEN:-}" ]]; then
  auth=(-H "Authorization: Bearer $GITHUB_TOKEN")
fi
releases=$(curl -fsSL "${auth[@]}" "https://api.github.com/repos/$repo/releases?per_page=30") ||
  die "could not query the GitHub API (rate limit? set GITHUB_TOKEN)"
tag=$(jq -r '[.[] | select((.draft or .prerelease | not)
  and any(.assets[]; .name | test("_linux_.*part1_of_")))][0].tag_name // empty' <<<"$releases")
[[ -n "$tag" ]] || die "no release with a Linux build found"
newVersion="${tag#v}"

if [[ "$newVersion" == "$oldVersion" ]]; then
  echo "openz-update: already at $oldVersion"
  exit 0
fi

sums=$(curl -fsSL "https://github.com/$repo/releases/download/$tag/RELEASE_SHA256.txt")

prefix="OpenZ_${newVersion}_linux_part"
count=$(sed -nE "s/^[0-9a-f]{64} +\*?${prefix}1_of_([0-9]+)\.tar\.xz\$/\1/p" <<<"$sums")
[[ -n "$count" ]] || die "${prefix}1_of_N.tar.xz not in RELEASE_SHA256.txt (asset layout changed?)"

hashes=""
for ((i = 1; i <= count; i++)); do
  name="${prefix}${i}_of_${count}.tar.xz"
  hex=$(sed -nE "s/^([0-9a-f]{64}) +\*?${name}\$/\1/p" <<<"$sums")
  [[ -n "$hex" ]] || die "$name not in RELEASE_SHA256.txt (asset layout changed?)"
  # basenc --base16 wants upper-case hex.
  sri="sha256-$(tr a-f A-F <<<"$hex" | tr -d "\n" | basenc --base16 -d | base64 -w0)"
  hashes+="    \"$sri\"\\n"
done

# Replace everything between `partHashes = [` and its `];`.
sed -i \
  -e "s|^  version = \"$oldVersion\";\$|  version = \"$newVersion\";|" \
  -e "/^  partHashes = \[\$/,/^  \];\$/{/^    \"/d;s|^  \];\$|${hashes}  ];|}" \
  "$file"

[[ $(grep -c '^    "sha256-' "$file") -eq "$count" ]] || die "failed to write hashes into $file"
echo "openz-update: $oldVersion -> $newVersion"
