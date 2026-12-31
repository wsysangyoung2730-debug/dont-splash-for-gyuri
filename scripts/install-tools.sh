#!/usr/bin/env bash
# Install the verified release binaries locally without changing the user's shell.
set -euo pipefail
cd "$(dirname "$0")/.."

case "$(uname -s)-$(uname -m)" in
    Darwin-arm64)
        os=macos
        arch=aarch64
        rojo_sha=e593e4745960116d0d869ffd2362d7bda5c2d6ff89ad890867da0f409eac922b
        stylua_sha=34490cc709eecb943296cd4604580a723d875d456a61cf7403875bfd49e486dc
        selene_sha=f320eede54718c3c64239c435aedbecf26bd76fc9841cd5fd5b77622057ac37d
        ;;
    Linux-x86_64)
        os=linux
        arch=x86_64
        rojo_sha=4d451aa970f3c5f2bd28382fab7998c4e4e15c2090ba5dbd59b807d6eeacd863
        stylua_sha=0614b17b21f02f8ac6f39723c5a2f1920c3421ecefa4e5a79e0e7a871d821849
        selene_sha=713a9c35758e51ca008a00f6fdc2bdfe36504a04212f06e63013fa5a6fe41168
        ;;
    *) echo "Use rokit install on this platform." >&2; exit 1 ;;
esac

mkdir -p .tools/bin
tmp=$(mktemp -d .tools/install.XXXXXXXX)
trap 'rm -rf "$tmp"' EXIT

install_tool() {
    local name=$1 tag_prefix=$2 suffix=$3 sha=$4 spec repo version archive
    spec=$(awk -F '"' -v name="$name" '$1 ~ ("^" name " *=") { print $2 }' aftman.toml)
    repo=${spec%@*}
    version=${spec##*@}
    archive="$name-$version-$suffix.zip"
    if [[ "$name" == stylua ]]; then
        archive="stylua-$suffix.zip"
    fi
    curl -fsSL --retry 4 --retry-all-errors --connect-timeout 30 \
        "https://github.com/$repo/releases/download/$tag_prefix$version/$archive" \
        -o "$tmp/$name.zip"
    echo "$sha  $tmp/$name.zip" | shasum -a 256 -c -
    unzip -q "$tmp/$name.zip" "$name" -d "$tmp"
    install -m 755 "$tmp/$name" ".tools/bin/$name"
    ".tools/bin/$name" --version
}

install_tool rojo v "$os-$arch" "$rojo_sha"
install_tool stylua v "$os-$arch" "$stylua_sha"
install_tool selene "" "$os" "$selene_sha"
