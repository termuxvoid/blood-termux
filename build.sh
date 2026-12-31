#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")" && pwd)
version=$(<"$root/VERSION")
commit=c3b7430d145ebedb7248e0b92a86780d14c8c211
seed_sha=6722f48ec0407017595c0539682077132385607710f1657e3766884a6483365b
repo=https://github.com/anomalyco/blood
ndk=${ANDROID_NDK_HOME:-${ANDROID_NDK_LATEST_HOME:?Set ANDROID_NDK_HOME}}
export BLOOD_CC="$ndk/toolchains/llvm/prebuilt/linux-x86_64/bin/clang"
"$BLOOD_CC" --version

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
git clone --quiet --depth=1 --branch "$version" "$repo.git" upstream
test "$(git -C upstream rev-parse HEAD)" = "$commit"
git -C upstream apply --whitespace=error "$root/termux.patch"
sh upstream/tools/stage-bootstrap-ws.sh "$work/src"

curl -fLSs --retry 3 "$repo/releases/download/$version/blood-${version#v}-linux-x86_64.tar.gz" -o seed.tar.gz
echo "$seed_sha  seed.tar.gz" | sha256sum -c -
mkdir seed
tar -xzf seed.tar.gz -C seed
./seed/blood --version

mkdir -p blood/bin blood/share/std-src
export BLOOD_STD_STORE=0 BLOOD_CPU=generic BLOOD_OBJ_CACHE=0 BLOOD_JOBS=4 BLOOD_CALLS=off
(
    cd src
    "$work/seed/blood" build blood.drive.main --release --target android-arm64 -o "$work/blood/bin/blood"
)
bin=blood/bin/blood
file "$bin"
readelf -h "$bin" | grep -E 'Machine:.*AArch64'
readelf -lW "$bin" | grep -F 'Requesting program interpreter: /system/bin/linker64]'
readelf -dW "$bin" > dynamic
grep -F 'Shared library: [libc.so]' dynamic
if grep -E 'NEEDED.*(libc\.so\.6|ld-linux|libpthread\.so)' dynamic; then exit 1; fi

cp "$root/VERSION" blood/
cp upstream/{LICENSE,THIRD-PARTY-NOTICES.md,UNICODE-LICENSE.txt} blood/share/
cp "$root/LICENSE" blood/share/LICENSE.termux
cp -R upstream/{std,package.blood} blood/share/std-src/
echo 'Workspace { members: ["std"] }' > blood/share/std-src/workspace.blood
archive=blood-$version-android-arm64.tar.xz
mkdir -p "$root/dist"
tar -cJf "$root/dist/$archive" blood
cd "$root/dist"
sha256sum "$archive" > SHA256SUMS.txt
