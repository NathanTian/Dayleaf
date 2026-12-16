#!/bin/bash
# Sign and notarize the current Dayleaf build with Xcode's Apple Accounts.
set -euo pipefail
cd "$(dirname "$0")/.."
usage() {
    echo "Usage: Tools/release.sh prepare TEAM_ID | submit | finish" >&2
    exit 2
}
root="$PWD/build/distribution"
archive="$root/Dayleaf.xcarchive"
app="$archive/Products/Applications/Dayleaf.app"
case "${1:-}" in
prepare)
    team="${2:-}"
    [[ "$team" =~ ^[A-Z0-9]{10}$ ]] || usage
    if [[ -e "$root" ]]; then
        echo "请先保留或移走已有的 build/distribution，避免覆盖正在公证的版本。" >&2
        exit 1
    fi
    ./test.sh
    ./build.sh "$archive/Products/Applications"
    codesign -f -s - --options runtime --entitlements Widgets/entitlements.plist "$app/Contents/PlugIns/LeafWidget.appex"
    codesign -f -s - --options runtime "$app"
    codesign --verify --deep --strict "$app"
    /usr/bin/python3 - "$root" "$team" "$(uname -m)" <<'PY'
import sys, datetime, pathlib, plistlib
root = pathlib.Path(sys.argv[1])
team, cpu = sys.argv[2:]
archive = root / "Dayleaf.xcarchive"
relative = "Applications/Dayleaf.app"
product = archive / "Products" / relative
info = plistlib.loads((product / "Contents/Info.plist").read_bytes())
props = {k:info[k] for k in ("CFBundleIdentifier", "CFBundleVersion", "CFBundleShortVersionString")}
props.update(ApplicationPath=relative, Architectures=[cpu], SigningIdentity="Sign to Run Locally", Team=team,
             IconPaths=[relative+"/Contents/Resources/Dayleaf.icns"])
now = datetime.datetime.now(datetime.timezone.utc).replace(tzinfo=None)
metadata = dict(ArchiveVersion=2, CreationDate=now, Name="Dayleaf", SchemeName="Dayleaf", ApplicationProperties=props)
(archive / "Info.plist").write_bytes(plistlib.dumps(metadata))
opts = dict(method="developer-id", destination="upload", teamID=team,
            signingStyle="automatic", manageAppVersionAndBuildNumber=False)
(root / "upload.plist").write_bytes(plistlib.dumps(opts))
PY
    echo "已准备归档，可用 Tools/release.sh submit 提交 Apple 公证。"
    ;;
submit)
    test -f "$root/upload.plist"
    if [[ -d "$archive/Submissions" ]]; then
        echo "已存在提交记录，请使用 Tools/release.sh finish 查询状态。" >&2
        exit 1
    fi
    xcodebuild -exportArchive -archivePath "$archive" -exportOptionsPlist "$root/upload.plist" \
        -exportPath "$root/submission" -allowProvisioningUpdates
    ;;
finish)
    cd "$root"
    if [[ ! -d "accepted/Dayleaf.app" ]]; then
        xcodebuild -exportNotarizedApp -archivePath "$archive" -exportPath "$root/accepted"
    fi
    signed="$root/accepted/Dayleaf.app"
    xcrun stapler validate "$signed" || xcrun stapler staple "$signed"
    xcrun stapler validate "$signed"
    codesign --verify --strict --deep "$signed"
    spctl --assess --type execute -vv "$signed"
    syspolicy_check distribution "$signed"
    mkdir -p image
    ditto "$signed" image/Dayleaf.app
    if [[ ! -L image/Applications ]]; then ln -s /Applications image/Applications; fi
    ditto -c -k --keepParent --sequesterRsrc "$signed" "Dayleaf-$(uname -m).zip"
    hdiutil create -ov -volname "叶历 Dayleaf" -srcfolder image -format UDZO -fs HFS+ "Dayleaf-$(uname -m).dmg"
    hdiutil verify "Dayleaf-$(uname -m).dmg"
    echo "$root"
    ;;
*) usage ;;
esac
