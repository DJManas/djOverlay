# Report newer upstream versions and changed branch tips.
#
# Usage: nix run .#check-updates [-- FLAKE]   (FLAKE defaults to this
# flake's own source; the file has no shebang, it is only run via the app)
#
# Current versions come from the flake itself; how to look upstream is in
# the `checks` table below (a package missing there is reported, so a new
# package doesn't silently go unchecked). GitHub's API allows 60 anonymous
# requests per hour; export GITHUB_TOKEN to raise that.

flake="${1:-.}"

# package -> "<kind> <argument>"
#   release      owner/repo: newest GitHub release, prereleases skipped
#                (they're test builds), non-digit tag prefix ("v",
#                "playtest-") dropped
#   prerelease   owner/repo: same, prereleases included (OpenApoc
#                publishes nothing else)
#                Both take an optional tag regex after owner/repo, for
#                repos that publish other release series too (DuneCity:
#                android-v*, v*-mac; OpenRA: release-*; remc2: releases
#                without Magic Carpet 1)
#   asset        owner/repo regex: like release, but only releases with a
#                file whose name matches (OpenZ: some are Windows only)
#   commit       owner/repo: compare the default branch tip with src.rev
#   simulide2    -: newest "Sources" zip build on simulide.com
#   none         reason: not checked
declare -A checks=(
  [colibri]="release JustVugg/colibri"
  [croftengine]="commit stohrendorf/CroftEngine"
  [crack-attack]="none upstream inactive since 2005, no release feed"
  [dunecity]="release dunecity-project/dunecity ^v[0-9.]+$"
  [dunedynasty]="release gameflorist/dunedynasty"
  [freeserf]="commit freeserf/freeserf"
  [freesynd]="commit bni/revolt"
  [future-cursors]="commit yeyushengfan258/Future-cursors"
  [iso2god-rs]="release iliazeus/iso2god-rs"
  [ja2-stracciatella]="release ja2-stracciatella/ja2-stracciatella"
  [openra-playtest]="prerelease OpenRA/OpenRA ^playtest-"
  [openapoc]="prerelease OpenApoc/OpenApoc"
  [opend2k]="release OpenD2K/opend2k"
  [openfodder]="release OpenFodder/openfodder"
  [openfodder-editor]="commit OpenFodder/editor"
  [openjazz]="release AlisterT/openjazz"
  [opensc2k]="release OpenSC2K/OpenSC2K"
  [openz]="asset playopenz/OpenZ _linux_.*part1_of_"
  [rapx]="commit heshamhabib/rapx"
  [reg2]="release reG2-project/reG2"
  [relive]="release AliveTeam/alive_reversing ^github-v"
  [remc2]="prerelease turican0/remc2 -hw-mc2"
  [s25rttr]="commit Return-To-The-Roots/s25client"
  [simulide2]="simulide2 -"
  [steamcleaner]="release Solganis/SteamCleaner"
  [strike-hd]="release Icedomega13/StrikeHDCollection"
  [trx-tombraider]="release LostArtefacts/TRX ^trx-"
  [tyrian3d]="release duke4e/Tyrian3D ^v"
  [ufo-alien-atak]="prerelease KarelMazanek/UFO-Alien-Atak-OpenSource"
  [velocity-next]="release Mordaur/Velocity-Next"
  [zed-platformio]="commit igor-mauricio/zed-platformio"
)

if [[ -t 1 ]]; then
  red=$'\e[31m' green=$'\e[32m' yellow=$'\e[33m' reset=$'\e[0m'
else
  red="" green="" yellow="" reset=""
fi

github() {
  local auth=()
  if [[ -n "${GITHUB_TOKEN:-}" ]]; then
    auth=(-H "Authorization: Bearer $GITHUB_TOKEN")
  fi
  curl -fsSL "${auth[@]}" -H "Accept: application/vnd.github+json" "https://api.github.com/$1"
}

current=$(nix eval --json "$flake#packages.x86_64-linux" --apply '
  builtins.mapAttrs (_: p: {
    version = p.version;
    rev = p.src.rev or null;
    build = p.passthru.build or null;
  })')

updates=0
changes=0
failures=0

report() { # name, current, state(ok|update|changed|skip|error), detail
  local color
  case "$3" in
    ok) color=$green ;;
    update) color=$yellow; updates=$((updates + 1)) ;;
    changed) color=$yellow; changes=$((changes + 1)) ;;
    skip) color="" ;;
    error) color=$red; failures=$((failures + 1)) ;;
  esac
  printf '%-18s %-27s %s%s%s\n' "$1" "$2" "$color" "$4" "$reset"
}

report_version() {
  local name=$1 version=$2 pinned=$3 latest=$4 label=$5
  if [[ "$latest" == "$pinned" ]]; then
    report "$name" "$version" ok "up to date"
  elif printf '%s\n' "$latest" "$pinned" | LC_ALL=C sort -V -s -C; then
    report "$name" "$version" skip "upstream ${label}$latest is older than or equivalent to the pin"
  else
    report "$name" "$version" update "-> ${label}$latest"
  fi
}

for name in $(jq -r 'keys[]' <<<"$current"); do
  version=$(jq -r --arg n "$name" '.[$n].version' <<<"$current")

  if [[ -z "${checks[$name]:-}" ]]; then
    report "$name" "$version" error "no check configured in check-updates.sh"
    continue
  fi
  read -r kind arg <<<"${checks[$name]}"

  case "$kind" in
    release | prerelease | asset)
      read -r repo tagFilter <<<"$arg"
      assetFilter=""
      if [[ "$kind" == asset ]]; then
        assetFilter=$tagFilter
        tagFilter=""
      fi
      if ! latest=$(github "repos/$repo/releases?per_page=30" |
        jq -er --arg kind "$kind" --arg filter "${tagFilter:-.}" --arg asset "$assetFilter" '[.[] | select((.draft | not)
          and ($kind == "prerelease" or (.prerelease | not))
          and (.tag_name | test($filter))
          and ($asset == "" or any(.assets[]; .name | test($asset))))][0].tag_name
          | sub("^[^0-9]+"; "")'); then
        report "$name" "$version" error "could not query github.com/$repo"
      # Tracked releases use dotted numbers or an all-digit date, optionally
      # with a suffix (remc2: 0.9.23.0-alpha-stable-mc1-hw-mc2); sort -V
      # orders by the number first, so only two tags with the same number
      # are compared by their suffix text.
      elif [[ ! "$latest" =~ ^[0-9]+([.][0-9]+)*(-[0-9A-Za-z.-]+)?$ ||
              ! "$version" =~ ^[0-9]+([.][0-9]+)*(-[0-9A-Za-z.-]+)?$ ]]; then
        report "$name" "$version" error "cannot compare upstream tag $latest"
      else
        report_version "$name" "$version" "$version" "$latest" ""
      fi
      ;;

    commit)
      rev=$(jq -r --arg n "$name" '.[$n].rev' <<<"$current")
      if ! latest=$(github "repos/$arg/commits?per_page=1" |
        jq -er '.[0] | .sha + " " + (.commit.committer.date | .[:10])'); then
        report "$name" "$version" error "could not query github.com/$arg"
      elif [[ "${latest%% *}" == "$rev" ]]; then
        report "$name" "$version" ok "up to date"
      else
        report "$name" "$version" changed "branch tip changed -> ${latest:0:7} (${latest#* })"
      fi
      ;;

    simulide2)
      build=$(jq -r --arg n "$name" '.[$n].build' <<<"$current")
      if ! latest=$(curl -fsSL https://simulide.com/p/download200/ |
        grep -oE 'SimulIDE_2-R[0-9]+_Sources\.zip' |
        grep -oE 'R[0-9]+' | sort -V | tail -n1) || [[ -z "$latest" ]]; then
        report "$name" "$version" error "could not read simulide.com download page"
      elif [[ ! "$build" =~ ^R[0-9]+$ ]]; then
        report "$name" "$version" error "invalid pinned build $build"
      else
        report_version "$name" "$version" "$build" "$latest" "build "
      fi
      ;;

    none)
      report "$name" "$version" skip "not checked: $arg"
      ;;

    *)
      report "$name" "$version" error "unknown check kind '$kind'"
      ;;
  esac
done

echo
echo "$updates update(s) available, $changes branch tip(s) changed, $failures check(s) failed."
[[ $failures -eq 0 ]]
