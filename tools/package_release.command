#!/usr/bin/env bash
# Builds a standalone Apple Silicon app bundle: dist/Plumbob Engine.app
# It contains the unified self-contained .NET 9 + SDL3 client and in-process simulation engine, with zero game assets.
# Players choose their own installed game folder on first launch.
#   tools/package_release.command [VERSION]
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
version="${1:-0.13.7}"
build="$(date +%Y%m%d%H%M)"
dist="$root/dist"
target_app="$dist/Plumbob Engine.app"
work="$root/.package-staging/release-$build"
app="$work/Plumbob Engine.app"
publish_dir="$work/publish"
export DOTNET_CLI_HOME="${DOTNET_CLI_HOME:-$root/runtime/dotnet}"
export NUGET_PACKAGES="${NUGET_PACKAGES:-$root/runtime/nuget}"
mkdir -p "$DOTNET_CLI_HOME" "$NUGET_PACKAGES"

rm -rf "$app" "$publish_dir"
mkdir -p "$dist" "$work" "$publish_dir"

dotnet restore "$root/native/SimsSDL/SimsSDL.csproj" -r osx-arm64 \
  -p:EnableWindowsTargeting=true -p:NuGetAudit=false --disable-build-servers -nologo

dotnet clean "$root/native/SimsSDL/SimsSDL.csproj" -c Release -p:EnableWindowsTargeting=true --disable-build-servers -nologo >/dev/null
dotnet publish "$root/native/SimsSDL/SimsSDL.csproj" -c Release -r osx-arm64 --self-contained true \
  --no-restore -p:Version="$version" -p:InformationalVersion="$version" \
  -p:EnableWindowsTargeting=true -p:NuGetAudit=false -p:DebugType=None -p:DebugSymbols=false \
  -p:Deterministic=true -p:PathMap="$root=/src" --disable-build-servers -o "$publish_dir"

find "$publish_dir" -type f -name '*.pdb' -delete

mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$app/Contents/Frameworks"
find "$publish_dir" -maxdepth 1 -type f -exec cp {} "$app/Contents/MacOS/" \;
chmod 755 "$app/Contents/MacOS/SimsSDL"
if [[ ! -d "$publish_dir/Shaders" ]]; then
  echo "error: missing published Shaders directory at $publish_dir/Shaders" >&2
  exit 1
fi
cp -R "$publish_dir/Shaders" "$app/Contents/Resources/Shaders"
cp "$root/LICENSE" "$root/NOTICE.md" "$app/Contents/Resources/"
mkdir -p "$app/Contents/Resources/Packs"
for pack_name in lighting seasons cc-browser smart-free-will generations family-recipes; do
  pack_src="$root/packs/$pack_name"
  if [[ ! -f "$pack_src/pack.json" ]]; then
    echo "error: missing bundled pack at $pack_src" >&2
    exit 1
  fi
  cp -R "$pack_src" "$app/Contents/Resources/Packs/$pack_name"
  rm -rf "$app/Contents/Resources/Packs/$pack_name/shaders-hlsl"
  find "$app/Contents/Resources/Packs/$pack_name" -name '.DS_Store' -delete
done
if [[ -f "$root/dist/sims1-icon.icns" ]]; then
  cp "$root/dist/sims1-icon.icns" "$app/Contents/Resources/AppIcon.icns"
fi
if [[ -f "$root/dist/sims1-icon.png" ]]; then
  cp "$root/dist/sims1-icon.png" "$app/Contents/Resources/sims1-icon.png"
fi
sed -e "s/__VERSION__/$version/" -e "s/__BUILD__/$build/" "$root/native/SimsSDL/ReleaseInfo.plist" > "$app/Contents/Info.plist"

sdl_source="${SDL3_DYLIB:-}"
if [[ -z "$sdl_source" || ! -f "$sdl_source" ]]; then
  sdl_prefix="$(brew --prefix sdl3 2>/dev/null || true)"
  if [[ -n "$sdl_prefix" && -f "$sdl_prefix/lib/libSDL3.0.dylib" ]]; then
    sdl_source="$sdl_prefix/lib/libSDL3.0.dylib"
  elif [[ -f "/opt/homebrew/opt/sdl3/lib/libSDL3.0.dylib" ]]; then
    sdl_source="/opt/homebrew/opt/sdl3/lib/libSDL3.0.dylib"
  elif [[ -f "/opt/homebrew/lib/libSDL3.0.dylib" ]]; then
    sdl_source="/opt/homebrew/lib/libSDL3.0.dylib"
  elif [[ -f "/usr/local/opt/sdl3/lib/libSDL3.0.dylib" ]]; then
    sdl_source="/usr/local/opt/sdl3/lib/libSDL3.0.dylib"
  fi
fi
if [[ -z "$sdl_source" || ! -f "$sdl_source" ]]; then
  echo "error: could not locate libSDL3.0.dylib (set SDL3_DYLIB or install with: brew install sdl3)" >&2
  exit 1
fi
sdl_real="$(python3 -c 'import os, sys; print(os.path.realpath(sys.argv[1]))' "$sdl_source")"
cp -f "$sdl_real" "$app/Contents/Frameworks/libSDL3.0.dylib"
chmod 755 "$app/Contents/Frameworks/libSDL3.0.dylib"

install_name_tool -id "@rpath/libSDL3.0.dylib" "$app/Contents/Frameworks/libSDL3.0.dylib"
codesign --force --deep --sign - "$app"

game_args=(--platform macos)
if [[ -d "$root/runtime/game" ]]; then game_args+=(--game "$root/runtime/game"); fi
if [[ -n "${SIMS_GAME_DIR:-}" ]]; then game_args+=(--game "$SIMS_GAME_DIR"); fi
python3 "$root/tools/checks/check_release_bundle.py" "$app" "${game_args[@]}"
zip_name="Plumbob-Engine-macOS-arm64.zip"
ditto -c -k --sequesterRsrc --keepParent "$app" "$work/$zip_name"
mkdir "$work/unpacked"
ditto -x -k "$work/$zip_name" "$work/unpacked"
codesign --verify --deep --strict --verbose=1 "$work/unpacked/Plumbob Engine.app"

if [[ -e "$target_app" ]]; then mv "$target_app" "$work/previous-Plumbob Engine.app"; fi
mv "$app" "$target_app"
zip_path="$dist/$zip_name"
mv -f "$work/$zip_name" "$zip_path"
rm -rf "$work"
echo "Built $target_app and $zip_path"
