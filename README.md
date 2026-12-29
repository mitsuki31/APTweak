# APTweak

**APTweak** (*Aim for Performance Tweak*) is a shell module designed to boost device performance by tuning Android system properties and settings through the ADB shell.

The module can be applied from a computer over ADB or directly on-device using apps such as Brevent and Bugjaeger.

Tested successfully on Android 10 and Android 13.

> [!WARNING]
> Use this module at your own risk. The author is not responsible for any damage or issues caused by its use.
> If your device becomes unstable or lags after installation, uninstall the module and reboot your device; some configurations may be incompatible with your device.
>
> Installation may increase battery consumption. This module is **not intended for daily use**.

## Usage

1. Clone this repository (requires [Git](https://git-scm.com/)). If Git is not installed, install it with your package manager (`apt` or `pkg` on Termux):

   ```bash
   apt install git -y
   ```

   ```bash
   git clone https://github.com/mitsuki31/APTweak.git && cd APTweak
   ```

   Alternatively, use this command.

   ```bash
   curl -fSL https://github.com/mitsuki31/APTweak/archive/refs/heads/master.zip -o APTweak.zip && unzip APTweak.zip && cd APTweak
   ```

2. Apply the module using ADB shell:

   ```bash
   adb push core /data/local/tmp/
   adb shell sh /data/local/tmp/core --install
   ```

> [!NOTE]
> If you are using an ADB-based app such as Brevent, run the script directly on the device (Termux/Brevent):
>
> ```bash
> sh core --install
> ```

## Commands

```
 Usage: sh core <action> [options]

 Actions:
   -i, --install, install        Apply performance tweaks
   -u, --uninstall, uninstall    Restore original values
   -f, --fix, fix                Revert individual tweaks
   --status                      Show current tweak state
   -h, --help                    Show this help

 Options:
   --yes                         Skip confirmation prompts
   --dry-run                     Print commands without executing them
   --preset mild|balanced|aggressive
                                 Tweak profile (default: balanced)
```

| Command | Description |
| ------- | ----------- |
| `-i` \| `--install` \| `install` | Apply the performance tweaks to the system (modifies system properties and settings). |
| `-f` \| `--fix` \| `fix` | Revert individual tweaks that may be incompatible with your device. If the issue persists, uninstall the module with `-u`. |
| `-u` \| `--uninstall` \| `uninstall` | Remove the module's tweaks from the system. Reboot the device afterwards. |
| `-h` \| `--help` | Show usage information and the list of options. |
| `--yes` | Skip confirmation prompts. Required for the destructive steps (`am kill-all`, `dumpsys deviceidle force-idle`) in non-interactive shells. |
| `--dry-run` | Print every command that would be executed without running it. |
| `--status` | Show the current and expected values for the managed properties and settings. |
| `--preset mild\|balanced\|aggressive` | Select a tweak profile. `mild` applies properties and settings only. `balanced` (default) also applies the thermal/power service settings and the confirmation-gated destructive steps. `aggressive` is identical to `balanced` but skips the confirmation prompt. |

> [!IMPORTANT]
> After installing the module, **do not reboot your device**. Some configurations may revert to their defaults on reboot while others may not, which can cause unexpected system behavior on some devices. In practice rebooting is usually safe, but reinstall the module if an unintended reboot occurs.
>
> To ensure all changes are reverted to their defaults, uninstall the module first and then reboot the device.

## FAQ

### Device lag after installation

If your device lags after installation, try reverting individual tweaks with `--fix`:

```bash
adb shell sh /data/local/tmp/core --fix
```

If the problem persists, uninstall the module and reboot your device. The device may be incompatible with some of the tweaks.

To uninstall the module:

```bash
adb shell sh /data/local/tmp/core --uninstall
```

### How to check whether the module is compatible with my device?

By default, the script uses two files under `/data/local/tmp`:

- `/data/local/tmp/aptweak.log` records the `[CMD]` and `[FAIL]` lines from the run. If `/data/local/tmp` is not writable, it falls back to `${TMPDIR:-/tmp}/aptweak.log`; if neither path is writable, logging is disabled.
- `/data/local/tmp/aptweak.err` temporarily captures the standard error output of each command. The file is removed after the command completes, and any captured error is included in the corresponding `[FAIL]` line. If `/data/local/tmp` is not writable, it falls back to `${TMPDIR:-/tmp}/aptweak.err` and then `/tmp/aptweak.err`.

`--help` and `--status` create neither file. The terminal output also includes `[CMD]`, `[FAIL]`, and `[SKIP]` lines:

- `[FAIL] <command>: <stderr>` — the tweak was rejected (for example, a property is read-only on your build).
- `[SKIP] <feature>` — the feature is not available on your Android version or device manufacturer.

If any `[FAIL]` line appears, the corresponding tweak is not compatible with your device; use `--fix` or `--uninstall` to revert it.

## License

Copyright &copy; 2024-2027 [Ryuu Mitsuki](https://github.com/mitsuki31). Licensed under the [MIT license](./LICENSE).
