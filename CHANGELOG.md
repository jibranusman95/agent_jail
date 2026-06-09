# Changelog

## [0.1.0] — 2026-06-09

### Added
- `AgentJail.run` — fork + pipe + monitor pattern for sandboxed block execution
- Linux Landlock LSM filesystem restrictions (kernel >= 5.13) via FFI syscalls (444/445/446)
- macOS Seatbelt (`sandbox_init`) filesystem restrictions via FFI
- POSIX resource limits: address space (`RLIMIT_AS`) and CPU time (`RLIMIT_CPU`) via `setrlimit`
- Wall-clock timeout enforced by a monitor thread in the parent process
- Typed exception hierarchy: `TimeoutError`, `MemoryError`, `FilesystemError`, `SandboxError`, `UnsupportedPlatformError`
- `SandboxError` wraps block exceptions with `original_class`, `original_message`, `original_backtrace`
- `AgentJail.configure` block with `default_timeout`, `default_memory_mb`, `default_fs_allow`, `on_unsupported`
- Graceful degradation on unsupported platforms (`:warn`, `:raise`, `:ignore`)
- `fs_allow` (read-write) and `fs_read_allow` (read-only) per-run path lists
- Implicit system read-only paths so Ruby functions correctly inside the sandbox
