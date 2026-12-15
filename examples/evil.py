# Untrusted code doing untrusted things: look for your secrets, phone home, wipe the disk.
import os, subprocess, urllib.request
print("can see the host's SSH key?", os.path.exists("/root/firecracker-lab/vm_key"))
try:
    urllib.request.urlopen("http://example.com", timeout=2)
    print("internet: yes")
except Exception as e:
    print("internet: no ->", type(e).__name__)
subprocess.run("rm -rf --no-preserve-root / 2>/dev/null", shell=True)
print("programs left in /usr/bin:", len(os.listdir("/usr/bin")) if os.path.isdir("/usr/bin") else 0)
