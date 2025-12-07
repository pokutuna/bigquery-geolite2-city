#!/bin/bash
# Upload GeoLite2-City CSV to GCS
#
# Usage:
#   ./setup_geolite2.sh <LICENSE_KEY> <GCS_PREFIX>
#   ./setup_geolite2.sh abc123 gs://my-bucket/geolite2

set -euo pipefail

LICENSE_KEY="${1:?Usage: $0 <LICENSE_KEY> <GCS_PREFIX>}"
GCS_PREFIX="${2:?Usage: $0 <LICENSE_KEY> <GCS_PREFIX>}"

WORK_DIR=$(mktemp -d)
trap "rm -rf ${WORK_DIR}" EXIT
cd "${WORK_DIR}"

echo "Downloading GeoLite2-City CSV..."
curl -sSL -o geolite2.zip \
  "https://download.maxmind.com/app/geoip_download?edition_id=GeoLite2-City-CSV&license_key=${LICENSE_KEY}&suffix=zip"

echo "Extracting..."
unzip -q geolite2.zip

echo "Uploading to ${GCS_PREFIX}..."
CSV_DIR=$(ls -d GeoLite2-City-CSV_*)
gcloud storage cp "${CSV_DIR}"/* "${GCS_PREFIX}/"

echo "Done."
gcloud storage ls -l "${GCS_PREFIX}/"
