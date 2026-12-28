# Installing

**Installing erases everything on the phone.** Only a OnePlus 5T has been used so far. No release has been published yet.

## You need

- A OnePlus 5T (dumpling) or 5 (cheeseburger) with an unlocked bootloader. Unlocking also erases the phone.
- Firmware from **OxygenOS 10.0.1 or newer**. The zip checks this and stops if it is older.
- A `vendor` partition. Phones that have run OxygenOS 10 or a recent /e/OS or LineageOS have one.
- `adb` and `fastboot` on a PC, a good USB cable and a charge above 50%.
- From the same release: the zip, `recovery.img` and `SHA256SUMS`.

The zip checks the phone, firmware and `vendor` before it writes anything.

## Before you start

- Back up photos, files, 2FA codes and chats, and check the copies on the PC.
- You cannot keep your data when coming from the official /e/OS: it is signed with other keys.
- Remove the screen lock and your accounts.

## Install

1. Check the files: `sha256sum -c SHA256SUMS`
2. `adb reboot bootloader`, or power off and hold Volume Up + Power. `fastboot devices` must list the phone.
3. `fastboot oem device-info` must say `Device unlocked: true`. If not: `fastboot oem unlock`, which erases the phone.
4. `fastboot flash recovery recovery.img`
5. Go straight to recovery without starting the old system: choose Recovery mode with the volume keys, or power off
   and hold Volume Down + Power.
6. "Factory reset" > "Format data/factory reset", and confirm.
7. "Apply update" > "Apply from ADB", then on the PC: `adb sideload e-VERSION-a17-DATE-UNOFFICIAL-oneplus5.zip`
   The PC may stop at 47% and still succeed: the phone's screen decides.
8. "Reboot system now". The first start can take 15 minutes.

Do not relock the bootloader. Do not add Google apps: microG is built in and there is no room for them.

## Updating

From an older build of this ROM: Settings > Updates > Install local update, and pick the new zip. Your apps and data stay.
Back up first. The updater does not find these builds by itself.

## If it goes wrong

- A firmware or vendor message: nothing was written. Install OxygenOS 10.0.1 first.
- "status 1" at `update_dynamic_partitions`: start
  ederevx's TWRP for the 4.19 kernel (2026-10-17) with `fastboot boot` and sideload the same zip there. This worked on
  a 5T.
- It stops during "Patching ...": do not reboot. Go back to the recovery menu and sideload again.
- Going back: flash the official [/e/OS recovery](https://doc.e.foundation/devices/dumpling/install), format data and
  sideload the official zip.

When you report a problem, say which phone and zip you used, and attach `adb logcat` output. Check it for private data
first.
