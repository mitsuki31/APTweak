# APTweak

**APTweak** stands for *Aim for Performance Tweak* Module. This module is designed to boost your device's performance by tweaking system properties and settings using ADB Shell.

If you're familiar with apps like Brevent and Bugjaeger, you can install this module directly on your Android device.

> [!WARNING]  
> PLEASE USE THIS AT YOUR OWN RISK!  
> I am not responsible for any issues that may occur on your device after using this module.
> If your device becomes laggy, uninstall the module and reboot your device.
> This may be due to some configurations being incompatible with your device.
>
> After installing this module, your device may consume more significantly battery.
> Therefore, it is **NOT RECOMMENDED** to use this module for daily use.

## Usage

- Clone this repository (requires [Git](https://git-scm.com/))
> If you don't have [Git](https://git-scm.com/) installed, install it using your package manager (`apt` or `pkg` for Termux).  
> ```bash
> apt install git -y
> ```
  ```bash
  git clone https://github.com/mitsuki31/APTweak.git
  ```

- Alternative method, [download the repository directly](https://github.com/mitsuki31/APTweak/archive/refs/heads/master.zip) (don't forget to extract it).

- Install the module using ADB Shell

  ```bash
  adb push core /data/local/tmp/
  adb shell sh /data/local/tmp/core --install
  ```

> [!NOTE]  
> If you're using an ADB-based app similar to Brevent, run it on-device (Termux/Brevent):
> ```bash
> sh path/to/APTweak/core --install
> ```

## Commands

```
Expected arguments:
    [-i|-u|-f]
    [--install|--uninstall|--fix]
    [install|uninstall|fix]
    [-h|--help]

Options:
    [--yes]
    [--dry-run]
    [--status]
    [--preset mild|balanced|aggressive]
```

| Command | Description |
| ------- | ----------- |
| `-i` \| `--install` \| `install` | Use and install this module to system (modifying system properties and settings). |
| `-f` \| `--fix` \| `fix` | Perform fix for incompatible tweaks. If still can't resolve the problem, please uninstall using `-u` command. |
| `-u` \| `--uninstall` \| `uninstall` | Uninstall and remove this module tweaks from system (please reboot the device when done). |
| `-h` \| `--help` | Show usage and the list of options. |
| `--yes` | Skip confirmation prompts. Needed for the destructive steps (`am kill-all`, `dumpsys deviceidle force-idle`) in non-interactive shells. |
| `--dry-run` | Print every command that would run without executing it. |
| `--status` | Show current vs expected values for the managed properties and settings. |
| `--preset mild\|balanced\|aggressive` | Select tweak profile. `mild`: properties and settings only. `balanced` (default): also thermal/power services and the confirm-gated destructive steps. `aggressive`: same as balanced, skips that confirmation. |

> [!IMPORTANT]  
> After installing this module, **do not reboot your device!** Some configuration might be changed to their default value after reboot, but some of them might not. This can cause to unexpected system behavior for some devices (but as far from my experience, it totally fine and just make sure you reinstall it if the reboot was undesired action).
> 
> However, it is recommended to uninstall it first and then reboot to ensure the system configurations are fully reverted back to their defaults.

## FAQ

### I'm having a lagging issue after installed it

If you're having lag issue after installation, try to fix by using `--fix` command:

```bash
adb shell sh /data/local/tmp/core --fix
```

And if the issue still persist, consider to uninstall this module and reboot your device. It might be your device incompatible with the module.

To uninstall this module, you can do this by using `--uninstall` command:

```bash
adb shell sh /data/local/tmp/core --uninstall
```

### How to check if this module is compatible with my device?

The script logs every `[CMD]` and `[FAIL]` line to `/data/local/tmp/aptweak.log` (falls back to `${TMPDIR:-/tmp}/aptweak.log` if that path is not writable). `--help` and `--status` create no log file. On the terminal you also see `[CMD]`, `[FAIL]`, and `[SKIP]` lines:

- `[FAIL] <command>: <stderr>` — the tweak was rejected (for example, a property is read-only on your build).
- `[SKIP] <feature>` — a feature is not available on your Android version or device manufacturer.

If any `[FAIL]` line appears, that tweak is not compatible with your device; use `--fix` or `--uninstall` to revert.

## License

Copyright &copy; 2024 [Ryuu Mitsuki](https://github.com/mitsuki31). Licensed under the [MIT license](./LICENSE).
