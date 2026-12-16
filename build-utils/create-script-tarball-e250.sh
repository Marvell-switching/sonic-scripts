#!/usr/bin/env bash
# File: ./build-utils/create-script-tarball-e250.sh

set -e
RELEASE=e250
R_TAR_GZ=r_${RELEASE}.tar.gz
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

cd "$PROJECT_DIR"

rm -f "$R_TAR_GZ"
tar czf "$R_TAR_GZ" \
    --exclude='files/202605/tl' \
    --exclude='files/202605/*teralynx*' \
    --exclude='files/202605/prestera_hwsku-esai-1.18.1-1*.tgz' \
    --exclude='files/202605/prestera_hwsku-esai-1.18.1-200.tgz' \
    --exclude='files/202605/prestera_hwsku.tgz' \
    --exclude='files/202605/1' \
    --transform='s|^build-utils/||' \
    files/202605 \
    sonic_build_script.sh \
    marvell_sonic_patch_script.sh \
    README.md \
    "build-utils/sbuild_r_${RELEASE}.sh"

echo "Created ${PROJECT_DIR}/${R_TAR_GZ}"
