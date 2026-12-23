# NFC service hangs after a card stops answering

Seen twice on a 5T on 2026-12-23, with the first ROM build, while an app was reading a
bank card. Not fixed. Workaround: turn NFC off and on.

## What the phone recorded

Android keeps the chip traffic of an NFC crash (`dumpsys nfc`, "NATIVE CRASH LOG"). Both hangs are the same:

| Time after the last answer | Direction | Message |
|---|---|---|
| 0 | to chip | data for the card; the chip accepts it (credit returned), the card does not answer |
| 30 s | to chip | `RF_DEACTIVATE_CMD`, type 03 (discovery) |
| +4 to 7 ms | from chip | a data packet |
| +1 to 2 ms | from chip | `RF_DEACTIVATE_NTF`, type 03 |
| +0.25 s | from chip | `RF_INTF_ACTIVATED_NTF`: the card is found again |
| +5.8 s | | `NfcService` watchdog "applyRouting" (6 s) aborts the process |

`RF_DEACTIVATE_RSP` is missing. In the normal deactivations looked at, it always comes before the notification.

## What this does and does not show

- The stack sent nothing more after the command, which fits waiting for that response.
- Not explained: `libnfc-nci` has its own 2 s timer for a missing response (`nfc_ncif_cmd_timeout`). There is no
  sign that it fired. So a fault in the stack is not ruled out.
- `nfc_ncif_process_event` drops malformed packets before they are recorded, so the response may have arrived damaged.
- Read without finding a cause: `nq-nci.c` (kernel), and `phNxpNciHal.cc` and `phTmlNfc.cc` in `hardware/nxp/nfc/pn8x`.

## Next step

Reproduce it with a test build that has kernel log access and `NXPLOG_*_LOGLEVEL=0x03` in `libnfc-nxp.conf`:
start reading a card, then move it away for 30 seconds. If the response shows up in the HAL log, the fault is above
the HAL; if not, it is in the driver or the chip.
