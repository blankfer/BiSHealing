"""The pictures of dev/look.lua's pages: python dev/look.py <out dir> <what lua printed>"""
import os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"
out = os.path.abspath(sys.argv[1])
shots = [l.split()[1:4] for l in open(sys.argv[2], encoding="utf-8", errors="replace") if l.startswith("SHOT")]


def go(s):
    name, w, h = s
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--allow-file-access-from-files",
                    f"--user-data-dir={os.environ['TEMP']}/lkh_{name}", f"--window-size={w},{h}",
                    f"--screenshot={out}/{name}.png", f"file:///{out}/{name}.html".replace("\\", "/")],
                   capture_output=True, timeout=50)


list(ThreadPoolExecutor(5).map(go, shots))
print(len(shots), "pictures")
