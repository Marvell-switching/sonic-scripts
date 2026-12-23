#!/usr/bin/env bash
# File: ./build-utils/create-script-tarball-esai.sh
#
# Create the customer release package r_<RELEASE>.tar.gz of an eSAI/SONiC build:
#   ./build-utils/create-script-tarball-esai.sh <SONIC_BRANCH> <RELEASE>
#   e.g. ./build-utils/create-script-tarball-esai.sh 202611 e300
#
# The package carries files/<SONIC_BRANCH> (without teralynx, other branch-tests and the
# hwsku tarballs of other eSAI versions), the build scripts, README.md and
# build-utils/sbuild_r_<RELEASE>.sh (written for the release: SONiC commit, eSAI package version).
#
# pSAI-only series lines: files/<SONIC_BRANCH>/series_marvell-prestera may be shared with a pSAI
# package. If it lists the pSAI-only patches below, they are removed from the packaged copy only
# (the repository series is not changed, pSAI builds keep them). See r_e250 (SONiC 202605):
#   29411-...   already upstream in the eSAI SONiC base commit, "patch does not apply"
#   3046-...    points sai.mk at the pSAI package, conflicts with esai/0200-esai.mk-*.patch
# The 202611 series has no such lines, so nothing is removed there.

set -e
if [ $# -ne 2 ]; then
    echo "Usage: $0 <SONIC_BRANCH> <RELEASE>   e.g. $0 202611 e300" >&2
    exit 1
fi
BRANCH="$1"
RELEASE="$2"
R_TAR_GZ=r_${RELEASE}.tar.gz
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
PSAI_ONLY_PATCHES_RE='^(29411-|3046-)'

cd "$PROJECT_DIR"
[ -d "files/$BRANCH" ] || { echo "ERROR: files/$BRANCH not found" >&2; exit 1; }
[ -f "build-utils/sbuild_r_${RELEASE}.sh" ] || { echo "ERROR: build-utils/sbuild_r_${RELEASE}.sh not found" >&2; exit 1; }

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

mkdir -p "$STAGE/files"
cp -a "files/$BRANCH" "$STAGE/files/"
cp -a sonic_build_script.sh marvell_sonic_patch_script.sh README.md "$STAGE/"
cp -a "build-utils/sbuild_r_${RELEASE}.sh" "$STAGE/"

SERIES="$STAGE/files/$BRANCH/series_marvell-prestera"
if grep -q -E "$PSAI_ONLY_PATCHES_RE" "$SERIES"; then
    sed -i -E "/${PSAI_ONLY_PATCHES_RE}/d" "$SERIES"
    echo "Removed pSAI-only patch lines from the packaged series_marvell-prestera"
fi

# Keep only the hwsku tarball of this release (the release number is the part after the last '-')
REL_NUM="${RELEASE#e}"
HWSKU_EXCLUDES=()
for f in "$STAGE/files/$BRANCH"/prestera_hwsku-esai-*.tgz; do
    [ -e "$f" ] || continue
    case "$(basename "$f")" in
        prestera_hwsku-esai-*-"${REL_NUM}".tgz) ;;
        *) HWSKU_EXCLUDES+=(--exclude="files/$BRANCH/$(basename "$f")") ;;
    esac
done

rm -f "$R_TAR_GZ"
tar czf "$R_TAR_GZ" -C "$STAGE" \
    --exclude="files/$BRANCH/tl" \
    --exclude="files/$BRANCH/*teralynx*" \
    --exclude="files/$BRANCH/prestera_hwsku.tgz" \
    --exclude="files/$BRANCH/1" \
    "${HWSKU_EXCLUDES[@]}" \
    "files/$BRANCH" \
    sonic_build_script.sh \
    marvell_sonic_patch_script.sh \
    README.md \
    "sbuild_r_${RELEASE}.sh"

echo "Created ${PROJECT_DIR}/${R_TAR_GZ}"
