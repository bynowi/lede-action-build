"""Keep the most recent successful prereleases of this modem profile."""
import json
import os
import re
import subprocess
import sys


def candidates(releases, profile, keep, current):
    if keep < 1:
        raise ValueError("At least one prerelease must be retained")
    pattern = re.compile(
        rf"MIHOME-LEDE-Fluent-4G-{re.escape(profile)}-v\d+\.\d+\.\d+-(beta|rc)\.\d+-\d+-\d+"
    )
    marker = f"<!-- mihome-release:luci-theme-fluent-4g:{profile} -->"
    eligible = []
    for release in releases:
        if release["draft"] or not release["prerelease"] or release.get("immutable"):
            continue
        if not pattern.fullmatch(release["tag_name"]) or marker not in (release["body"] or ""):
            continue
        assets = {a["name"] for a in release["assets"] if a["state"] == "uploaded"}
        if {"versions.conf", "sha256sums"} <= assets and any(a.endswith(".img.gz") for a in assets):
            eligible.append(release)
    eligible.sort(key=lambda r: (r["published_at"], r["id"]), reverse=True)
    return [r for r in eligible[keep:] if r["tag_name"] != current]


if __name__ == "__main__":
    with open(sys.argv[1], encoding="utf-8") as stream:
        releases = [item for page in json.load(stream) for item in page]
    profile = os.environ["MODEM_PROFILE"]
    keep = int(os.environ["KEEP_PRERELEASES"])
    current = os.environ["CURRENT_TAG"]
    if not any(r["tag_name"] == current and not r["draft"] for r in releases):
        sys.exit("Published release not visible; skipping deletion")
    for release in candidates(releases, profile, keep, current):
        path = f"repos/{os.environ['GITHUB_REPOSITORY']}/releases/{release['id']}"
        latest = json.loads(subprocess.check_output(["gh", "api", path]))
        if latest["updated_at"] == release["updated_at"]:
            print("Removing prerelease", release["tag_name"])
            subprocess.run(["gh", "api", "--method", "DELETE", path], check=True)
