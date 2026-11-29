# shellcheck shell=bash
# Per-shell native-Windows cgo environment for opentile-go, matching the
# integration-windows CI job (.github/workflows/ci.yml). Source it from Git Bash:
#
#   source scripts/devenv.sh
#
# Nothing here touches the global PATH, so MSVC/Qt builds elsewhere are
# unaffected. Tool locations (override with OT_TOOLS):
#   $OT_TOOLS/winlibs/mingw64/bin   winlibs GCC 15.3 (msvcrt), same zip as CI
#   $OT_TOOLS/vcpkg                 vcpkg at vcpkg.json's builtin-baseline
#   pkg-config                      choco install pkgconfiglite (as CI)
# One-time codec build (20-40 min): ot_vcpkg_install

OT_TOOLS="${OT_TOOLS:-$HOME/tools/mingw-go}"
OT_REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# winlibs bin must come before Git Bash's /mingw64/bin, whose libstdc++-6 /
# libgcc_s would otherwise be loaded at test runtime (0xc0000139).
export PATH="$OT_TOOLS/winlibs/mingw64/bin:$PATH"
export CC=gcc CXX=g++ CGO_ENABLED=1
# GCC bug 54412 guard, same as CI and the vcpkg overlay triplet.
export CGO_CFLAGS="-O2 -g -Wa,-muse-unaligned-vector-move"
export CGO_CXXFLAGS="-O2 -g -Wa,-muse-unaligned-vector-move"
export VCPKG_ROOT="$OT_TOOLS/vcpkg"
export PKG_CONFIG='C:\ProgramData\chocolatey\bin\pkg-config.exe'
export PKG_CONFIG_PATH="$(cygpath -w "$OT_REPO/vcpkg_installed/x64-mingw-static/lib/pkgconfig")"
[ -d "$OT_REPO/sample_files" ] && export OPENTILE_TESTDIR="$OT_REPO/sample_files"

# Git Bash has no make; winlibs ships GNU make as mingw32-make.
command -v make >/dev/null 2>&1 || make() { mingw32-make "$@"; }

ot_vcpkg_install() {
  (cd "$OT_REPO" && "$VCPKG_ROOT/vcpkg" install \
    --triplet x64-mingw-static \
    --overlay-triplets="$OT_REPO/.github/vcpkg-triplets" \
    --x-install-root="$OT_REPO/vcpkg_installed")
}

gcc --version | head -1
[ -x "$(cygpath -u "$PKG_CONFIG")" ] || echo "devenv: pkg-config missing - run 'choco install pkgconfiglite -y' (admin)" >&2
[ -d "$OT_REPO/vcpkg_installed/x64-mingw-static" ] || echo "devenv: codecs not built yet - run ot_vcpkg_install" >&2
