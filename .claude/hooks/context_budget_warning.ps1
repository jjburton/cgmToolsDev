<#
.SYNOPSIS
    PostToolUse hook: tells the main session its context size once it passes the handoff budget.

.DESCRIPTION
    Every call re-sends the whole conversation, so calls above ~200k context dominate token use.
    Reads the last assistant usage from the transcript tail and, at 180k and every further 40k, adds a
    note for Claude and a line for the user. Each level warns once per session. Subagent tool calls are skipped.
#>
$ErrorActionPreference = "Stop"

$WARN_START_TOKENS = 180000
$WARN_STEP_TOKENS = 40000
$TAIL_BYTES = 262144

$hookInput = [Console]::In.ReadToEnd() | ConvertFrom-Json
if ($null -ne $hookInput.agent_id -and "$($hookInput.agent_id)" -ne "") {
    exit 0
}

$transcriptPath = "$($hookInput.transcript_path)"
if (-not (Test-Path -LiteralPath $transcriptPath -PathType Leaf)) {
    [Console]::Error.WriteLine("context_budget_warning: transcript not found at '$transcriptPath'.")
    exit 1
}

$stream = [System.IO.File]::Open($transcriptPath, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
try {
    $start = [Math]::Max(0L, $stream.Length - $TAIL_BYTES)
    [void]$stream.Seek($start, [System.IO.SeekOrigin]::Begin)
    $reader = New-Object System.IO.StreamReader($stream)
    $tail = $reader.ReadToEnd()
} finally {
    $stream.Dispose()
}

$contextTokens = $null
$lines = $tail -split "`n"
for ($index = $lines.Length - 1; $index -ge 0; $index--) {
    $line = $lines[$index]
    if ($line -notmatch '"type":"assistant"' -or $line -notmatch '"usage"') { continue }
    try { $entry = $line | ConvertFrom-Json } catch { continue }   # first line of the tail may be cut
    $usage = $entry.message.usage
    if ($null -eq $usage) { continue }
    $contextTokens = [int64]$usage.input_tokens + [int64]$usage.cache_read_input_tokens + [int64]$usage.cache_creation_input_tokens
    break
}
if ($null -eq $contextTokens -or $contextTokens -lt $WARN_START_TOKENS) {
    exit 0
}

$level = $WARN_START_TOKENS + [Math]::Floor(($contextTokens - $WARN_START_TOKENS) / $WARN_STEP_TOKENS) * $WARN_STEP_TOKENS
$stateDirectory = Join-Path $env:TEMP "claude-context-budget"
New-Item -ItemType Directory -Path $stateDirectory -Force | Out-Null
$statePath = Join-Path $stateDirectory "$($hookInput.session_id).txt"
if ((Test-Path -LiteralPath $statePath) -and [int64](Get-Content -LiteralPath $statePath -Raw) -ge $level) {
    exit 0
}
Set-Content -LiteralPath $statePath -Value $level -Encoding ascii

$contextK = [Math]::Round($contextTokens / 1000)
$note = "Context is about ${contextK}k tokens, past the ~200k handoff budget in CLAUDE.md / .claude/rules/coordinator-workers.md (Token budget). " +
    "Every further call re-sends all of it. Finish the current step, write a handoff note in the Branches/Branch_*.md notes, " +
    "and tell the user to continue in a fresh session. Do not start new investigation in this session."
@{
    systemMessage = "Context ~${contextK}k tokens: time to hand off to a fresh session."
    hookSpecificOutput = @{
        hookEventName = "PostToolUse"
        additionalContext = $note
    }
} | ConvertTo-Json -Compress
exit 0
