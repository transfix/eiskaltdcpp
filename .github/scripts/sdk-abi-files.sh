#!/usr/bin/env bash
# Stage the files a consumer of the core SDK needs to match libeiskaltdcpp's ABI:
#   - dht/*.h (and the generated proto/*.pb.h when NMDCpb is on), which the
#     dcpp/ headers include;
#   - share/eiskaltdcpp/build-flags.txt, one compile definition per line for
#     each layout-changing option that is ON (same format as
#     recipes/eiskaltdcpp/build.sh writes).
# Prints the flags= value for eiskaltdcpp-sdk.txt, read from CMakeCache.txt,
# so the manifest records what the build actually used (WITH_NMDCPB is forced
# OFF at configure time when protobuf is missing).
#
# Usage: sdk-abi-files.sh <build-dir> <sdk-dir> <version>
set -euo pipefail

BUILD="$1"
SDK="$2"
VERSION="$3"
CACHE="${BUILD}/CMakeCache.txt"

[ -f "${CACHE}" ] || { echo "sdk-abi-files: ${CACHE} not found" >&2; exit 1; }

# Value of a BOOL option in the cache, normalised to ON/OFF.
cache_bool() {
  local v
  v=$(sed -n "s/^$1:BOOL=//p" "${CACHE}" | tail -1)
  case "$(echo "${v}" | tr '[:lower:]' '[:upper:]')" in
    ON|1|TRUE|YES|Y) echo ON ;;
    *) echo OFF ;;
  esac
}

# Options that change the layout of public classes (keep in step with
# recipes/eiskaltdcpp/build.sh).
ABI_OPTS=(LUA_SCRIPT WITH_DHT WITH_NMDCPB)
# Recorded in the manifest's flags= line (the ABI options plus the others the
# workflow sets, for information).
FLAG_OPTS=(NO_UI_DAEMON LUA_SCRIPT WITH_DHT WITH_NMDCPB USE_MINIUPNP USE_IDN2 PERL_REGEX)

inc="${SDK}/include/eiskaltdcpp"
share="${SDK}/share/eiskaltdcpp"
mkdir -p "${share}"
{
  echo "# eiskaltdcpp ${VERSION}: compile definitions a consumer of include/eiskaltdcpp needs"
  for o in "${ABI_OPTS[@]}"; do
    if [ "$(cache_bool "$o")" = ON ]; then echo "$o"; fi
  done
} > "${share}/build-flags.txt"

if [ "$(cache_bool WITH_DHT)" = ON ]; then
  mkdir -p "${inc}/dht"
  cp dht/*.h "${inc}/dht/"
fi
if [ "$(cache_bool WITH_NMDCPB)" = ON ]; then
  mkdir -p "${inc}/proto"
  cp "${BUILD}"/dcpp/proto/*.pb.h "${inc}/proto/"
fi

flags=""
for o in "${FLAG_OPTS[@]}"; do
  flags="${flags:+${flags};}${o}=$(cache_bool "$o")"
done
echo "${flags}"
