#!/usr/bin/env bash
# File: ./build-utils/create-script-tarball-e250.sh
#
# The eSAI E2.5.0 package is built on SONiC 202605 commit bea8fa9b1 (see sbuild_r_e250.sh).
# files/202605/series_marvell-prestera is shared with the pSAI P8.20.0 package, which builds
# on a different commit (08559af01) and also lists these two patches, not valid for eSAI:
#   29411-device-Nokia-7215-sai.profile-createSwitchTimeout-180s.patch
#       Already upstream in bea8fa9b1 (87b9712bf), so it does not apply ("patch does not apply").
#       It only touches the Nokia 7215 (armhf) device.
#   3046-marvell-prestera-sai.mk-1.18.1-3-P8.20.0.patch
#       Points sai.mk to the pSAI mrvllibsai 1.18.1-3. eSAI sets its own version in
#       esai/0200-esai.mk-*.patch, and 3046 changes the same lines.
# The package therefore carries a copy of files/202605 without these two series lines.
# files/202605/series_marvell-prestera in the repository is not changed, pSAI builds keep it.

set -e
RELEASE=e250
R_TAR_GZ=r_${RELEASE}.tar.gz
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
PSAI_ONLY_PATCHES_RE='^(29411-|3046-)'

cd "$PROJECT_DIR"

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

mkdir -p "$STAGE/files"
cp -a files/202605 "$STAGE/files/"
cp -a sonic_build_script.sh marvell_sonic_patch_script.sh README.md "$STAGE/"
cp -a "build-utils/sbuild_r_${RELEASE}.sh" "$STAGE/"

SERIES="$STAGE/files/202605/series_marvell-prestera"
if ! grep -q -E "$PSAI_ONLY_PATCHES_RE" "$SERIES"; then
    echo "ERROR: expected pSAI-only patch lines not found in series_marvell-prestera" >&2
    exit 1
fi
sed -i -E "/${PSAI_ONLY_PATCHES_RE}/d" "$SERIES"
echo "Removed pSAI-only patch lines from the packaged series_marvell-prestera"

rm -f "$R_TAR_GZ"
tar czf "$R_TAR_GZ" -C "$STAGE" \
    --exclude='files/202605/tl' \
    --exclude='files/202605/*teralynx*' \
    --exclude='files/202605/prestera_hwsku-esai-1.18.1-1*.tgz' \
    --exclude='files/202605/prestera_hwsku-esai-1.18.1-200.tgz' \
    --exclude='files/202605/prestera_hwsku.tgz' \
    --exclude='files/202605/1' \
    files/202605 \
    sonic_build_script.sh \
    marvell_sonic_patch_script.sh \
    README.md \
    "sbuild_r_${RELEASE}.sh"

echo "Created ${PROJECT_DIR}/${R_TAR_GZ}"
