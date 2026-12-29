"""Publish a verified Windows validation run using the GitHub CLI."""
import argparse
import hashlib
import json
import re
import subprocess
import tempfile
import zipfile
from pathlib import Path

REPO = "skeyboy/simultaneous_interpreter"
ARCHES = ("universal", "x64", "arm64")


def require(ok, message):
    if not ok:
        raise ValueError(message)


def api(path, *args):
    data = subprocess.check_output(["gh", "api", f"repos/{REPO}/{path}", *args])
    return json.loads(data)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def collect(run_id, cache, out):
    run = api(f"actions/runs/{run_id}")
    require(run["conclusion"] == "success" and run["path"] == ".github/workflows/windows.yml"
            and run["head_repository"]["full_name"] == REPO
            and run["event"] in ("push", "workflow_dispatch", "release"),
            "Expected a successful, trusted Windows validation run")
    rows = api(f"actions/runs/{run_id}/artifacts?per_page=100")["artifacts"]
    checks = {}
    identity = None
    for arch in ARCHES:
        name = "simultaneous-interpreter-windows-" + arch
        matches = [r for r in rows if r["name"] == name and not r["expired"]]
        require(len(matches) == 1, f"Missing or ambiguous artifact: {name}")
        item = matches[0]
        archive = cache / f"{item['id']}.zip"
        if not archive.exists():
            print("Downloading", name, flush=True)
            with tempfile.NamedTemporaryFile(dir=cache, delete=False) as tmp:
                part = Path(tmp.name)
            try:
                with part.open("wb") as stream:
                    subprocess.run(["gh", "api", f"repos/{REPO}/actions/artifacts/{item['id']}/zip"],
                                   stdout=stream, check=True)
                require("sha256:" + sha(part.read_bytes()) == item["digest"], "Invalid download")
                part.replace(archive)
            finally:
                part.unlink(missing_ok=True)
        require("sha256:" + sha(archive.read_bytes()) == item["digest"], f"Invalid archive: {archive}")
        with zipfile.ZipFile(archive) as z:
            results = [n for n in z.namelist() if n.endswith(".result.json")]
            require(len(results) == 1, f"Expected one result for {arch}")
            meta = json.loads(z.read(results[0]))
            version = meta["version"]
            require(re.fullmatch(r"\d+\.\d+\.\d+\+\d+", version) and meta["architecture"] == arch
                    and meta["buildMode"] == "release", f"Unexpected package identity for {arch}")
            current = tuple(meta[k] for k in ("version", "webBranch", "webCommit", "webMode",
                                               "webResourceSha256", "webArchiveSha256"))
            if identity is None:
                identity = current
            require(identity == current, "Mismatched versions or Web inputs")
            stem = f"simultaneous-interpreter-{version}-windows-{arch}-release"
            expected = {stem + "-setup.exe"}
            if arch != "universal":
                expected.add(stem + "-portable.zip")
            lines = z.read(stem + ".sha256").decode("ascii").splitlines()
            hashes = {n: h for h, n in (line.split() for line in lines)}
            require(set(hashes) == expected and len(lines) == len(expected), "Unexpected file set")
            for filename, digest in hashes.items():
                data = z.read(filename)
                require(sha(data) == digest, f"Hash mismatch: {filename}")
                (out / filename).write_bytes(data)
                checks[filename] = digest
    sums = "".join(f"{h}  {n}\n" for n, h in sorted(checks.items())).encode()
    (out / "SHA256SUMS.txt").write_bytes(sums)
    checks["SHA256SUMS.txt"] = sha(sums)
    return run, identity, checks


def check_assets(assets, checks):
    found = set()
    for asset in assets:
        name = asset["name"]
        require(name in checks and name not in found and asset["state"] == "uploaded"
                and asset["digest"] == "sha256:" + checks[name], f"Conflicting asset: {name}")
        found.add(name)
    return checks.keys() - found


def verify_tag(tag, commit):
    refs = api("git/matching-refs/tags/" + tag)
    if not any(r["ref"] == "refs/tags/" + tag for r in refs):
        return False
    require(api("commits/" + tag)["sha"] == commit, f"Refusing to move {tag}")
    return True


def publish(run, identity, checks, out, write):
    version, branch, web, mode, *_ = identity
    tag = "v" + version.split("+")[0]
    commit = run["head_sha"]
    print(f"{REPO}  {tag}  {commit}  {version}  {branch}  {web}  {mode}", flush=True)
    tagged = verify_tag(tag, commit)
    releases = json.loads(subprocess.check_output([
        "gh", "api", "--paginate", "--slurp", f"repos/{REPO}/releases?per_page=100"]))
    matches = [r for page in releases for r in page if r["tag_name"] == tag]
    require(len(matches) <= 1, f"Multiple releases for {tag}")
    notes = (f"Windows Release {version}\n\n"
             "推荐下载文件名含 universal 的 .exe 安装包，自动选择 x64 或 ARM64。也可以下载对应架构的 portable.zip，完整解压后运行。\n\n"
             f"前端 `{branch}` · `{web[:12]}` · `{mode}`\n\n"
             f"[GitHub Actions #{run['run_number']}]({run['html_url']}) · 校验文件 `SHA256SUMS.txt`")
    if matches:
        release = matches[0]
        require(tagged or (release["draft"] and release["target_commitish"] == commit),
                "Release target mismatch")
        if release["draft"]:
            require(release["target_commitish"] == commit and run["html_url"] in release["body"],
                    "Unrelated draft, refusing to publish")
        missing = check_assets(release["assets"], checks)
        if not release["draft"]:
            require(not missing, "Published release is incomplete, refusing to modify it")
            print(release["html_url"])
            return
    else:
        missing = set(checks)
    if not write:
        print("Dry run. Would upload:", *sorted(missing), sep="\n")
        return
    if not tagged:
        api("git/refs", "-f", "ref=refs/tags/" + tag, "-f", "sha=" + commit)
    if not matches:
        release = api("releases", "-f", "tag_name=" + tag, "-f", "target_commitish=" + commit,
                      "-f", "name=译员同传 " + version + " · Windows", "-f", "body=" + notes,
                      "-F", "draft=true")
    endpoint = "releases/" + str(release["id"])
    if missing:
        print("Uploading", *sorted(missing), flush=True)
        subprocess.run(["gh", "release", "upload", tag, "-R", REPO, *sorted(missing)],
                       cwd=out, check=True)
    draft = api(endpoint)
    require(draft["draft"] and draft["tag_name"] == tag and verify_tag(tag, commit)
            and not check_assets(draft["assets"], checks), "Release verification failed")
    result = api(endpoint, "-X", "PATCH", "-F", "draft=false")
    require(not result["draft"] and not check_assets(result["assets"], checks), "Publish failed")
    print(result["html_url"])
    for asset in result["assets"]:
        print(asset["browser_download_url"])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--run", type=int, required=True, help="Windows validation run ID")
    parser.add_argument("--cache", type=Path, help="Cache of Actions ZIPs named by artifact ID")
    parser.add_argument("--publish", action="store_true", help="Create tag and publish (default is dry run)")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as tmp:
        out = Path(tmp)
        cache = args.cache or out
        cache.mkdir(parents=True, exist_ok=True)
        run, identity, checks = collect(args.run, cache, out)
        publish(run, identity, checks, out, args.publish)


if __name__ == "__main__":
    main()
