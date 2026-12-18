# caffeinate-win

Like `caffeinate` for Mac, but for Windows. It keeps your PC (and optionally the
display) awake, with the same flags as the macOS command.

```powershell
caffeinate                       # prevent idle sleep until Ctrl+C
caffeinate -dims                 # also keep the display on, until Ctrl+C
caffeinate -di -t 28800          # stay awake for 8 hours, display on
caffeinate -i python train.py    # stay awake while a command runs
caffeinate -w 12345              # stay awake until process 12345 exits
```

## Install

Open PowerShell (no admin needed) and run:

```powershell
irm https://raw.githubusercontent.com/ahartlba/caffeinate-win/main/install.ps1 | iex
```

This puts `caffeinate` in `%LOCALAPPDATA%\Programs\caffeinate-win` and adds that folder
to your user `PATH`. It works right away in that window. Terminals that were already
open need a restart.

From a clone instead:

```powershell
git clone https://github.com/ahartlba/caffeinate-win
powershell -ExecutionPolicy Bypass -File .\caffeinate-win\install.ps1
```

## Usage

```
caffeinate [-dimsu] [-t timeout] [-w pid] [command [arguments...]]
```

| Option | Effect |
|---|---|
| `-d` | Keep the display on |
| `-i` | Prevent idle sleep (the default if no flag is given) |
| `-m` | Accepted for compatibility; Windows has no disk-idle equivalent |
| `-s` | Prevent system sleep, only while on AC power (like macOS) |
| `-u` | Declare user activity: turns the display on, 5 seconds unless `-t` is given |
| `-t <seconds>` | Hold the assertion for this many seconds |
| `-w <pid>` | Hold the assertion until that process exits |
| `-h`, `-v` | Help, version |

With a command, `caffeinate` stays awake until the command exits and passes on its exit
code. Without a command, `-t` or `-w`, it runs until you press Ctrl+C.

To check that it's working, run `powercfg /requests` in an admin terminal while
`caffeinate` is running.

## Differences from macOS

- Closing the laptop lid still sleeps the machine. That is set in the Windows power
  plan, and no program can override it.
- `-m` has no effect.
- When you stop it with Ctrl+C, `cmd` may ask `Terminate batch job (Y/N)?`. Either
  answer is fine, since the sleep block is already released.

## How it works

It calls the Windows API
[`SetThreadExecutionState`](https://learn.microsoft.com/windows/win32/api/winbase/nf-winbase-setthreadexecutionstate),
the same one PowerToys Awake uses. It re-checks the power source every 5 seconds,
so `-s` stops applying when you unplug and applies again when you plug back in.
Windows drops the request as soon as `caffeinate` exits, so it can't leave your PC
stuck awake.

## Uninstall

```powershell
irm https://raw.githubusercontent.com/ahartlba/caffeinate-win/main/uninstall.ps1 | iex
```

## License

MIT
