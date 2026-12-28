# Unofficial /e/OS for the OnePlus 5 and 5T

/e/OS 4.6.1 on Android 17 (LineageOS 24.0 base) with the 4.19 kernel for msm8998 by
[ederevx](https://github.com/ederevx). One build covers the OnePlus 5 (cheeseburger) and 5T (dumpling).

**This is an unofficial build. It is not made, tested or supported by /e/ Foundation or Murena. Installing it
erases your phone, and you do it at your own risk.**

This repo holds the build recipe, not the source itself: the exact commit of every project, our patches and the
build scripts.

## Status

[Beta 3](https://github.com/ArnoldDeRuiter/eos-oneplus-msm8998/releases/tag/v4.6.1-a17-beta3) ([changes](CHANGELOG.md)). Test results below are from one OnePlus 5T, partly with earlier betas.
Questions and test results: [/e/OS forum](https://community.e.foundation/t/unofficial-build-oneplus-5t-dumpling-for-e-os-a17-4-6/86922)
or [XDA](https://xdaforums.com/t/unofficial-build-oneplus-5t-dumpling-for-e-os-a17-4-6.4814313/).

| Part | OnePlus 5T | OnePlus 5 |
|---|---|---|
| Boot, encryption, SELinux enforcing | works | starts, reported by a forum user |
| Sideload without existing system partitions | works | not tested |
| First install from official /e/OS (5T) or LineageOS 22.2 (5) | works, reported by a forum user | works, reported by a forum user |
| Updating over this ROM with the updater app, data kept | works | not tested |
| Wi-Fi, calls, texts, mobile data | works | not tested |
| NFC | reads cards, but can hang: [details](docs/nfc-hang.md) | not tested |
| Bluetooth, camera, fingerprint, GPS | works | not tested |

Installing: [docs/install.md](docs/install.md).

## Build

Needs Ubuntu 24.04 or Manjaro on x86-64, 32 GB RAM and about 200 GB free on an SSD. A full build takes a few hours.
The source goes into a compressed volume in `storage/`; other places can be set in `config.env`, e.g.
`export SSD=/data SSD_IS_DIR=1`.

```bash
tools/mount.sh                 # source volume and zram swap; uses sudo
tools/fetch.py 12 --locked     # the exact commits in sources.lock
tools/keys.sh                  # creates your own signing keys in keys/
tools/patch.sh                 # applies patches/
tools/guard.sh &               # stops the build when a disk runs low
tools/run.sh bacon             # memory-capped build
tools/keys.sh                  # again: now also creates a key for each system module
tools/sign.sh release/NAME     # signs the modules and writes the installable zip
```

If a pinned commit disappears from ederevx's repos, `tools/fetch.py` can use our forks, where each one is tagged
`eos-pin-<commit>`: `export EDEREVX_MIRROR=https://github.com/ArnoldDeRuiter/eos-`

Back up `keys/`. An update signed with other keys does not install over the old one.

| Path | Content |
|---|---|
| `sources.lock` | path, URL, branch and commit of every project |
| `resolved.xml` | the /e/OS `v4.6-a17` manifest merged with `manifests/oneplus-msm8998.xml` |
| `manifests/` | device, kernel, vendor and HAL repos for the 5 and 5T |
| `patches/` | our changes to the source |
| `tools/` | fetch, patch, build and signing scripts |

## Changes to the source

Everything is fetched unmodified, then `tools/patch.sh` applies these. /e/OS's apps and features are unchanged.

| Patch | Project | Why |
|---|---|---|
| `0001` | `build/blueprint` | Lets the build run with 32 GB RAM. Does not affect the ROM |
| `0002` | device tree | Keeps 256 MiB free in `product` instead of 1.1 GiB. Without it /e/OS's apps do not fit |
| `0003` | device tree | Leaves out boot image signing with a key that is public. It would only matter on a relocked phone, and you should not relock |
| `0004` | `vendor/lineage` | Keeps the installer from unmounting `/cache` on a first install, which stops it with status 1. Tested on a 5T |
| `0005` | `frameworks/base` | Makes the text selection bar readable in dark theme. Tested on a 5T |

`tools/patch.sh` also adds a symlink that avoids needless recompiling. The kernel and `frameworks/base` are unmodified.

## Credits and licences

- [ederevx](https://github.com/ederevx): 4.19 kernel, device tree, vendor files and HALs for msm8998
- [/e/ Foundation](https://e.foundation) and [LineageOS](https://lineageos.org)

This build was made with the help of Claude, Anthropic's AI assistant: it helped with the build setup, debugging, patches
and documentation.

The scripts and docs here are under Apache 2.0. Each patch has the licence of the project it changes. The kernel is
GPL-2.0; its source is the `kernel/oneplus/msm8998` line in `sources.lock`.
