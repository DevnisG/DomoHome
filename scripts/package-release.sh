set -euo pipefail
project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

verify_app() {
    local app="$1" architecture="$2" info="$1/Contents/Info.plist" intent version build
    codesign --verify --deep --strict "$app"
    version="$(plutil -extract CFBundleShortVersionString raw "$info")"
    build="$(plutil -extract CFBundleVersion raw "$info")"
    if ! grep -Fq "MARKETING_VERSION = $version;" "$project_root/DomoHome.xcodeproj/project.pbxproj" ||
       ! grep -Fq "CURRENT_PROJECT_VERSION = $build;" "$project_root/DomoHome.xcodeproj/project.pbxproj"; then
        echo "App version $version ($build) does not match the project" >&2
        exit 2
    fi
    [[ "$(plutil -extract CFBundleIdentifier raw "$info")" == org.domohome.DomoHome ]]
    [[ "$(plutil -extract DomoHomeTuyaMessageEnvironment raw "$info")" == PROD ]]
    [[ "$(plutil -extract LSMinimumSystemVersion raw "$info")" == 14.0 ]]
    [[ "$(lipo -archs "$app/Contents/MacOS/DomoHome")" == "$architecture" ]]
    [[ "$(lipo -archs "$app/Contents/Helpers/TuyaMessageService")" == "$architecture" ]]
    for intent in TurnLightOnIntent TurnLightOffIntent OpenDoorIntent; do
        [[ "$(plutil -extract "actions.$intent.identifier" raw "$app/Contents/Resources/Metadata.appintents/extract.actionsdata")" == "$intent" ]]
    done
    "$app/Contents/Helpers/TuyaMessageService" --self-test
}

package_cask() {
    local app="$1" architecture="$2" output="$3" version name digest
    version="$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")"
    [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 2
    name="DomoHome-$version-$architecture.zip"
    ditto -c -k --keepParent "$app" "$output/$name"
    (cd "$output" && shasum -a 256 "$name" > "$name.sha256")
    digest="$(awk '{print $1}' "$output/$name.sha256")"
    [[ "$digest" =~ ^[a-f0-9]{64}$ ]] || exit 2
    mkdir "$output/Casks"
    sed -e "s/@VERSION@/$version/g" -e "s/@ARCH@/$architecture/g" -e "s/@SHA256@/$digest/g" \
        "$project_root/Packaging/domohome.rb.in" > "$output/Casks/domohome.rb"
}

if [[ "${1:-}" == --test-cask ]]; then
    app="${2:-$HOME/Applications/DomoHome.app}"
    [[ "$(basename "$app")" == DomoHome.app ]] || exit 2
    app="$(cd "$app" && pwd -P)"
    architecture="$(lipo -archs "$app/Contents/MacOS/DomoHome")"
    case "$architecture" in arm64|x86_64) ;; *) exit 2 ;; esac
    verify_app "$app" "$architecture"
    work="$(mktemp -d "${TMPDIR:-/tmp}/domohome-cask.XXXXXX")"
    trap 'rm -rf "$work"' EXIT
    package_cask "$app" "$architecture" "$work"
    cd "$work"
    shasum -a 256 -c *.zip.sha256
    unzip -p *.zip DomoHome.app/Contents/Info.plist | cmp - "$app/Contents/Info.plist"
    ruby -c Casks/domohome.rb
    export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_FROM_API=1 HOMEBREW_NO_ANALYTICS=1
    export HOMEBREW_CACHE="$work/cache" HOMEBREW_LOGS="$work/logs" HOMEBREW_DEVELOPER=1
    brew ruby -e '
    require "cask/cask_loader"
    require "digest"
    cask = Cask::CaskLoader.from_content(File.read("Casks/domohome.rb"))
    archive = Dir["*.zip"].fetch(0)
    abort unless cask.token == "domohome" && cask.sha256.to_s == Digest::SHA256.file(archive).hexdigest
    abort unless cask.url.to_s == "https://github.com/DevnisG/DomoHome/releases/download/v#{cask.version}/#{archive}"
    puts "PASS: #{cask.token} #{cask.version} #{cask.url}"
    '
    exit 0
fi

output_directory="${1:?Provide an absolute output directory outside the repository}"
identity="${DOMOHOME_SIGNING_IDENTITY:?Set a Developer ID Application signing identity}"
[[ "$identity" == "Developer ID Application:"* ]] || { echo "Distribution requires a Developer ID Application identity" >&2; exit 2; }
[[ "$output_directory" == /* && ! -e "$output_directory" && ! -L "$output_directory" ]] ||
    { echo "Choose a new absolute output directory" >&2; exit 2; }
parent="$(cd "$(dirname "$output_directory")" && pwd -P)"
case "$parent/" in "$project_root/"*) echo "Release output must be outside the repository" >&2; exit 2 ;; esac
output_directory="$parent/$(basename "$output_directory")"
runtime="${DOMOHOME_RELEASE_RUNTIME:-osx-arm64}"
case "$runtime" in osx-arm64) architecture=arm64 ;; osx-x64) architecture=x86_64 ;; *) exit 2 ;; esac
mkdir "$output_directory"
export DOMOHOME_HELPER_OUTPUT_ROOT="$output_directory/helper"
bash "$project_root/scripts/build-tuya-helper.sh" "$runtime"
xcodebuild -project "$project_root/DomoHome.xcodeproj" -scheme DomoHome \
    -configuration Release -derivedDataPath "$output_directory/DerivedData" \
    ARCHS="$architecture" CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="$identity" \
    TUYA_MESSAGE_ENVIRONMENT=PROD ENABLE_HARDENED_RUNTIME=YES OTHER_CODE_SIGN_FLAGS=--timestamp build
app="$output_directory/DomoHome.app"
ditto "$output_directory/DerivedData/Build/Products/Release/DomoHome.app" "$app"
verify_app "$app" "$architecture"
if [[ -n "${DOMOHOME_NOTARY_PROFILE:-}" ]]; then
    ditto -c -k --keepParent "$app" "$output_directory/submit.zip"
    xcrun notarytool submit "$output_directory/submit.zip" --keychain-profile "$DOMOHOME_NOTARY_PROFILE" --wait
    xcrun stapler staple "$app"
    xcrun stapler validate "$app"
    spctl --assess --type execute "$app"
    rm "$output_directory/submit.zip"
fi
package_cask "$app" "$architecture" "$output_directory"
