# fragpipe-mcp

MCP server for running [`fragpipe`](https://codeberg.org/caniko/fragpipe)
smoke tests and fix loops from agents.

The server is intentionally project-neutral. Tools accept `workdir`,
`config`, and `fragpipe_bin` parameters instead of assuming a particular game
checkout or Nix flake app.

## Tools

- `repeat_webrtc_1v1`
- `repeat_android_1v1`
- `repeat_android_ui`
- `android_doctor`
- `repeat_cross_platform_1v1`

## Example

```json
{
  "workdir": "/path/to/game",
  "config": "dev/fragpipe.android.toml.example",
  "max_runs": 1,
  "dry_run": true
}
```

Packaged builds put the pinned `fragpipe` binary on `PATH`. Use
`fragpipe_bin` when a project needs to test a local or alternate fragpipe
build.

## Codex Plugin

The repository also contains a Codex plugin manifest at
`.codex-plugin/plugin.json`, an MCP server config at `.mcp.json`, and fix-loop
skills under `skills/`. The plugin MCP command runs the packaged flake app:

```json
{
  "command": "nix",
  "args": ["run", "git+ssh://git@codeberg.org/caniko/fragpipe-mcp.git"]
}
```
