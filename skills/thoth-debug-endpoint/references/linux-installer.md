# The Linux installer (`install-thoth-linux.sh`)

Load this when the kit's Linux installer fails or a Linux host is in scope.

macOS is the main target; Amazon Linux 2023 is the first Linux host to expect (x86_64 and arm64; only the x86_64 install
was tested, by hand with the installer, and it is not yet in Aten's automated verification matrix). Debian 12, Ubuntu
22.04 and 24.04 and Rocky 9 are supported. Amazon Linux 2 (glibc 2.26) and RHEL, Rocky and Alma 8 are not: the x86_64
packages declare `glibc >= 2.34`. Do not promise other distributions.

| The installer said | Cause | Fix |
| --- | --- | --- |
| Exit 62, "could not import the key into a temporary keyring", on Amazon Linux 2023 | An old copy of the installer treated gpg's harmless import warning ("update your preferences ... algorithm mismatch", gpg exit 2) as a failure. | Get the current installer from Aten and rerun. The current one ignores the import status and checks the exported key itself, so a wrong or extra key is still refused. |
| Exit 62, "could not download ..." or "gpg is needed" | No route to `packages.atensecurity.com`, or `gpg` is not installed. | Fix the network path (proxy, firewall), or install `gpg` (`gnupg2` on dnf hosts), and rerun. |
| Exit 60, "the downloaded key is refused" | The key file does not hold exactly one public primary key with the pinned fingerprint. | Stop. Do not install the key by hand. Check the base URL, then ask Aten; compare against the fingerprint you confirmed out of band. |
| Exit 61 | Neither `apt` nor `dnf`/`yum` was found. | Use a supported distribution, or install the signed release binaries. |
| Exit 3 | Not run as root. | Rerun as root (`sudo`). |
| The package manager says it needs `glibc >= 2.34` or `libc6 (>= 2.34)` | An x86_64 host on Amazon Linux 2 or an EL8 distribution. | Not supported. Use a supported distribution; do not force the install. |
