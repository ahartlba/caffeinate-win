# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.0] - 2026-12-18

### Added

- `caffeinate` command for Windows with the same interface as the macOS one:
  `-d`, `-i`, `-m`, `-s`, `-u`, `-t <seconds>`, `-w <pid>` and an optional command to
  run, built on the Windows `SetThreadExecutionState` API.
- `-s` only applies while on AC power, like on macOS. The power source is
  re-checked every 5 seconds.
- `-h` / `--help` and `-v` / `--version`.
- One-line installer (`install.ps1`) that installs per user to
  `%LOCALAPPDATA%\Programs\caffeinate-win` and adds it to the user `PATH`, without
  admin rights. It also works from a local clone.
- Uninstaller (`uninstall.ps1`) that removes the files and the `PATH` entry.

[Unreleased]: https://github.com/ahartlba/caffeinate-win/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/ahartlba/caffeinate-win/releases/tag/v1.0.0
