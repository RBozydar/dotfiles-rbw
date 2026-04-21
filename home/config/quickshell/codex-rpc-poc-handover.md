---
title: "Codex RPC POC Handover"
summary: "Backend-only POC for Codex usage via app-server JSON-RPC, prepared for main shell developer handoff."
date: 2026-04-21
status: handover
owner: "main shell developer"
scope: "home/config/quickshell legacy runtime"
---

# Codex RPC POC Handover

## Purpose

This handover documents a backend-only POC that fetches Codex usage via local `codex app-server` JSON-RPC and emits normalized JSON for shell integration.

No UI integration is included in this POC.

## Implemented Artifacts

- Probe script:
    - `home/config/quickshell/scripts/codex_rpc_probe.py`
- Tests:
    - `home/config/quickshell/tests/test_codex_rpc_probe.py`
- Python gate updated to include new files:
    - `home/config/quickshell/scripts/python-check.sh`

## What The Probe Does

The script launches:

```bash
codex -s read-only -a untrusted app-server
```

Then performs:

1. JSON-RPC `initialize`
2. JSON-RPC `account/read`
3. JSON-RPC `account/rateLimits/read`

Then emits normalized JSON to stdout.

## CLI Interface

```bash
python3 home/config/quickshell/scripts/codex_rpc_probe.py --cwd /home/rbw/repo
```

Options:

- `--cwd`: working directory passed to the spawned Codex process (default current directory)
- `--codex-binary`: binary name/path (default `codex`)
- `--timeout`: per-request timeout seconds (default `8.0`)
- `--pretty`: pretty JSON output

Exit codes:

- `0` on success (`"ok": true`)
- `1` on probe error (`"ok": false`)

## JSON Contract

Success payload shape:

```json
{
    "ok": true,
    "provider": "codex",
    "source": "rpc",
    "workingDirectory": "/path",
    "fetchedAt": "2026-04-21T00:00:00Z",
    "account": {
        "account": {
            "type": "chatgpt",
            "email": "user@example.com",
            "plan": "prolite"
        },
        "requiresOpenAIAuth": false
    },
    "usage": {
        "fiveHour": {
            "usedPercent": 27.0,
            "remainingPercent": 73.0,
            "windowMinutes": 300,
            "resetsAt": "2026-04-21T05:00:00Z"
        },
        "weekly": {
            "usedPercent": 28.0,
            "remainingPercent": 72.0,
            "windowMinutes": 10080,
            "resetsAt": "2026-04-23T12:00:00Z"
        }
    },
    "credits": {
        "hasCredits": false,
        "unlimited": false,
        "remaining": 0.0
    }
}
```

Error payload shape:

```json
{
    "ok": false,
    "provider": "codex",
    "source": "rpc",
    "workingDirectory": "/path",
    "fetchedAt": "2026-04-21T00:00:00Z",
    "error": {
        "type": "rpc",
        "message": "human-readable error"
    }
}
```

## Important Behavior Notes

1. Backend semantics are explicit:
    - `usage.fiveHour` maps from Codex RPC `primary`
    - `usage.weekly` maps from Codex RPC `secondary`

2. `prolite` decode compatibility fallback is included:
    - Recent Codex builds can fail decoding WHAM usage payloads when `plan_type` is an unknown enum variant such as `prolite`.
    - In this case, Codex returns an error string containing raw JSON `body={...}`.
    - The probe extracts that body and normalizes usage/account/credits from it so output stays usable.

3. This is RPC-only:
    - No PTY fallback is implemented in this POC.
    - If RPC path fails in ways that do not include extractable body JSON, the script returns an error payload.

4. Network dependence:
    - Even though this is local RPC, Codex can call OpenAI backend APIs.
    - In sandboxed/offline contexts it can fail with network errors.

## Validation Runbook

Local gate:

```bash
cd home/config/quickshell
./scripts/python-check.sh
```

Current gate includes:

- `ruff` for both Python helper scripts/tests
- `mypy` for both helper scripts/tests
- `pytest` for both Python test files

Manual runtime check:

```bash
python3 home/config/quickshell/scripts/codex_rpc_probe.py --cwd /home/rbw/repo
```

## Integration Guidance For Main Shell Dev

Recommended minimal integration path:

1. Add a singleton service in `home/config/quickshell/services/` that runs this script on a slow interval (for example 60-300 seconds).
2. Parse JSON and expose stable fields:
    - `available` (from `ok`)
    - `errorMessage`
    - `fiveHourUsedPercent`
    - `weeklyUsedPercent`
    - `fiveHourResetsAt`
    - `weeklyResetsAt`
    - `creditsRemaining`
3. Render in a native chip/popout with stale-state handling.

## Known Limitations

- No PTY fallback for RPC failures.
- Error-body fallback relies on regex extraction from an error message string; it is defensive but still string-format dependent.
- No caching/stale-value persistence in the probe itself.
- No rate limiting/throttling beyond caller-controlled polling interval.

## Suggested Next Steps

1. Add a shell service wrapper and wire one status chip.
2. Add stale-value retention in the service layer (not necessarily in the probe).
3. Decide whether to keep the raw-error-body fallback or replace it once Codex decoder is fixed upstream.
4. If reliability issues appear, add optional PTY fallback behind a flag.

## Related Docs

- `home/config/quickshell/codexbar-integration-review.md`
- `home/config/quickshell/ARCHITECTURE.md`
