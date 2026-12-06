#!/usr/bin/env python3
"""Exercise the preview against isolated fixtures, never the runner's /boot."""
import hashlib
import json
import pathlib
import subprocess
import tempfile
import xml.etree.ElementTree as ET

root = pathlib.Path(__file__).resolve().parents[1]
xml = ET.parse(root / "manager/xe-huc-manager.plg").getroot()
assert xml.tag == "PLUGIN" and xml.attrib["name"] == "xe-huc-manager"
install, remove = [f.findtext("INLINE") for f in xml.findall("FILE")]
assert xml.findall("FILE")[1].attrib["Method"] == "remove"
def run(*cmd, success=True):
    p = subprocess.run(cmd, text=True, capture_output=True)
    print(p.stdout, p.stderr, sep="")
    assert (p.returncode == 0) == success, (cmd, p.returncode)
    return p.stdout

with tempfile.TemporaryDirectory(prefix="xe-huc-manager-test-") as directory:
    tmp = pathlib.Path(directory)
    # Test the actual PLG install/remove shell in an isolated runtime location.
    local = tmp / "usr/local"
    install_script = tmp / "install.sh"
    remove_script = tmp / "remove.sh"
    install_script.write_text(install.replace("/usr/local/", str(local) + "/"))
    remove_script.write_text(remove.replace("/usr/local/", str(local) + "/"))
    run("bash", "-n", str(install_script))
    run("bash", "-n", str(remove_script))
    run("bash", str(install_script))
    ctl = local / "sbin/xe-huc-manager"
    page = local / "emhttp/plugins/xe-huc-manager/xe-huc-manager.page"
    run("bash", "-n", str(ctl))
    run("php", "-l", str(page))
    endpoint = page.parent / "control.php"
    run("php", "-l", str(endpoint))
    assert ctl.is_file() and page.is_file() and endpoint.is_file()
    # Invoke the actual endpoint with isolated CSRF state and a fake controller.
    state = tmp / "var.ini"
    state.write_text('csrf_token="fixture-token"\n')
    fake = tmp / "mock-controller"
    marker = tmp / "called"
    fake.write_text("#!/bin/sh\nprintf '%s\\n' \"$*\" > " + str(marker) +
                    "\nif [ \"$1\" = check-updates ]; then printf '%s\\n' '[{\"tag_name\":\"test-tag\",\"prerelease\":true},{\"tag_name\":\"hidden\",\"draft\":true}]'; else echo fixture-success; fi\n")
    fake.chmod(0o755)
    test_endpoint = tmp / "test-control.php"
    test_endpoint.write_text(endpoint.read_text()
        .replace("/var/local/emhttp/var.ini", str(state))
        .replace(str(ctl), str(fake)))
    harness = tmp / "harness.php"
    harness.write_text("""<?php
$_SERVER['REQUEST_METHOD'] = $argv[1];
$_POST = json_decode($argv[2], true);
require $argv[3];
""")
    def request(method="POST", **fields):
        marker.unlink(missing_ok=True)
        p = subprocess.run(["php", str(harness), method, json.dumps(fields), str(test_endpoint)], text=True, capture_output=True)
        assert p.returncode == 0, p.stderr
        return json.loads(p.stdout)
    token = "fixture-token"
    for fields in [
        {"action":"disable"},
        {"action":"disable","csrf_token":"wrong","confirm":"next-boot"},
        {"action":"disable","csrf_token":[token],"confirm":"next-boot"},
        {"action":"disable","csrf_token":token},
        {"action":"unexpected","csrf_token":token,"confirm":"next-boot"},
        {"action":"restore","csrf_token":token,"confirm":"next-boot","backup":"../;id"},
        {"action":"stage-candidate","csrf_token":token,"confirm":"next-boot","path":"/etc/passwd"},
    ]:
        assert not request(**fields)["ok"]
        assert not marker.exists()
    assert not request("GET", csrf_token=token, action="disable", confirm="next-boot")["ok"]
    assert not marker.exists()
    assert request(csrf_token=token, action="disable", confirm="next-boot")["ok"]
    assert marker.read_text().strip() == "disable"
    assert request(csrf_token=token, action="restore", confirm="next-boot", backup="backup-Ab123456")["ok"]
    assert marker.read_text().strip() == "restore backup-Ab123456"
    releases = request(csrf_token=token, action="check-updates")
    assert releases["ok"] and releases["releases"] == [{"tag":"test-tag","prerelease":True}]
    state.unlink()
    assert not request(csrf_token=token, action="disable", confirm="next-boot")["ok"]
    assert not marker.exists()
    # Test-only substitutions: replace flash, lock, hardware and root checks.
    # The shipped controller remains unchanged.
    flash = tmp / "boot"
    active = flash / "config/plugins/xe-huc-backport/packages/6.18.58"
    backups = flash / "config/plugins/xe-huc-manager/backups"
    active.mkdir(parents=True)
    (flash / "bzimage").write_bytes(b"fixture-kernel")
    old = active / "xe-huc-backport-6.18.58-Unraid-1.txz"
    old.write_bytes(b"fixture-old-package")
    source = tmp / "fixture.txz"
    source.write_bytes(b"fixture-new-package")
    sha = lambda p: hashlib.sha256(p.read_bytes()).hexdigest()
    fixture = ctl.read_text()
    fixture = fixture.replace("/boot/", str(flash) + "/")
    fixture = fixture.replace("/var/lock/xe-huc-manager.lock", str(tmp / "lock"))
    fixture = fixture.replace("$(uname -r)", "6.18.58-Unraid")
    fixture = fixture.replace("[[ $EUID == 0 ]]", "true")
    fixture = fixture.replace("mountpoint -q /boot", "true")
    fixture = fixture.replace("7e21061909723d34f6961b7fac1dbde46697c13fff6a2d2dbdd144bb4e978732", sha(flash / "bzimage"))
    fixture = fixture.replace("4278f16fe63c64378461430a0721292e006a9c086ed5a430cd993083bcf9eff1", sha(source))
    mock = tmp / "fixture-controller.sh"
    mock.write_text(fixture)
    invoke = lambda *args, **kw: run("bash", str(mock), *map(str, args), **kw)
    bad = tmp / "bad.txz"
    bad.write_bytes(b"untrusted")
    invoke("stage-candidate", bad, success=False)
    assert old.read_bytes() == b"fixture-old-package"
    invoke("stage-candidate", source)
    new = active / "xe-huc-backport-6.18.58-Unraid-2.txz"
    assert new.read_bytes() == source.read_bytes() and not old.exists()
    run("sha256sum", "-c", str(new) + ".sha256")
    saved = next(backups.glob("backup-*"))
    assert (saved / old.name).read_bytes() == b"fixture-old-package"
    invoke("restore", saved.name, success=False)
    invoke("disable")
    assert not list(active.glob("*.txz"))
    invoke("restore", saved.name)
    assert old.read_bytes() == b"fixture-old-package" and not new.exists()
    run("sha256sum", "-c", str(old) + ".sha256")
    # Refuse a different kernel fingerprint without retiring the current package.
    (flash / "bzimage").write_bytes(b"different kernel")
    invoke("stage-candidate", source, success=False)
    assert old.exists()
    # Removing the UI must not remove the driver packages or backups.
    run("bash", str(remove_script))
    assert not ctl.exists() and not page.exists() and not endpoint.exists() and old.exists() and saved.exists()
print("Manager fixture tests passed.")
