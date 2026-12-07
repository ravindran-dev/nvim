import argparse
import glob
import hashlib
import json
import os
import sys

try:
    import browser_cookie3
except ImportError:
    print("ERROR: browser_cookie3 is not installed")
    sys.exit(0)


parser = argparse.ArgumentParser(description="Read the local LeetCode session")
parser.add_argument("--browser", choices=("brave", "chrome", "chromium", "firefox"))
parser.add_argument("--skip-session", action="append", default=[])
args = parser.parse_args()
skipped = set(args.skip_session)


def extract_from_loader(name, loader, cookie_file=None):
    try:
        kwargs = {"domain_name": "leetcode.com"}
        if cookie_file:
            kwargs["cookie_file"] = cookie_file
        cj = loader(**kwargs)
        cookies = {}
        for c in cj:
            if (c.name in ("LEETCODE_SESSION", "csrftoken")
                    and c.domain.lstrip(".").lower() == "leetcode.com"
                    and c.path in ("/", "/graphql", "/graphql/")
                    and not c.is_expired()):
                cookies[c.name] = c.value
        if "LEETCODE_SESSION" in cookies and "csrftoken" in cookies:
            digest = hashlib.sha256(cookies["LEETCODE_SESSION"].encode()).hexdigest()
            if digest in skipped:
                return None
            cookies["browser"] = name
            return cookies
    except Exception:
        pass
    return None


BROWSERS = [
    ("brave", getattr(browser_cookie3, "brave", None)),
    ("chrome", getattr(browser_cookie3, "chrome", None)),
    ("chromium", getattr(browser_cookie3, "chromium", None)),
    ("firefox", getattr(browser_cookie3, "firefox", None)),
]

for name, loader in BROWSERS:
    if loader is None or (args.browser and args.browser != name):
        continue
    res = extract_from_loader(name, loader)
    if res:
        print(json.dumps(res))
        sys.exit(0)

# Include additional profiles and Firefox's XDG configuration directory.
home = os.path.expanduser("~")
config_home = os.environ.get("XDG_CONFIG_HOME") or os.path.join(home, ".config")
profile_globs = [
    ("firefox", getattr(browser_cookie3, "firefox", None),
     os.path.join(config_home, "mozilla/firefox/*/cookies.sqlite")),
    ("firefox", getattr(browser_cookie3, "firefox", None),
     os.path.join(home, ".mozilla/firefox/*/cookies.sqlite")),
    ("brave", getattr(browser_cookie3, "brave", None), f"{home}/.config/BraveSoftware/Brave-Browser/*/Cookies"),
    ("chrome", getattr(browser_cookie3, "chrome", None), f"{home}/.config/google-chrome/*/Cookies"),
    ("chromium", getattr(browser_cookie3, "chromium", None), f"{home}/.config/chromium/*/Cookies"),
]

for name, loader, pattern in profile_globs:
    if loader is None or (args.browser and args.browser != name):
        continue
    for cookie_file in sorted(glob.glob(pattern)):
        res = extract_from_loader(name, loader, cookie_file=cookie_file)
        if res:
            print(json.dumps(res))
            sys.exit(0)

print("ERROR: Missing LEETCODE_SESSION or csrftoken cookies in browser")
