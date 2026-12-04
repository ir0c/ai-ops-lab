#Requires -Version 7
<#
.SYNOPSIS
  Summarizes recent Error/Warning events in plain English using a local LLM (Ollama).
#>
param(
    [int]$Hours = 24,
    [string]$Model = 'qwen3:8b'
)

function Invoke-LocalLLM {
    param(
        [Parameter(Mandatory)][string]$Prompt,
        [string]$System = 'You are a helpful assistant.',
        [string]$Model = 'qwen3:8b'
    )
    $body = @{
        model    = $Model
        messages = @(
            @{ role = 'system'; content = $System }
            @{ role = 'user';   content = $Prompt }
        )
        stream   = $false
        think    = $false
        options  = @{ temperature = 0.2 }   # low = more consistent, less creative
    } | ConvertTo-Json -Depth 5

    $r = Invoke-RestMethod -Uri 'http://localhost:11434/api/chat' -Method Post -Body $body -ContentType 'application/json'
    $r.message.content
}

function Get-RecentProblemEvents {
    param([int]$Hours = 24)
    $events = Get-WinEvent -FilterHashtable @{
        LogName   = 'System','Application'
        Level     = 2,3
        StartTime = (Get-Date).AddHours(-$Hours)
    } -ErrorAction SilentlyContinue

    # Group repeats so the model sees each problem once, with a count
    $events | Group-Object ProviderName, Id | ForEach-Object {
        $sorted = $_.Group | Sort-Object TimeCreated
        $last   = $sorted[-1]
        $msg    = "$($last.Message)" -replace '\s+', ' '
        if ($msg.Length -gt 300) { $msg = $msg.Substring(0, 300) + '...' }

        [pscustomobject]@{
            Provider  = $last.ProviderName
            Id        = $last.Id
            Level     = $last.LevelDisplayName
            Count     = $_.Count
            FirstSeen = $sorted[0].TimeCreated.ToString('g')
            LastSeen  = $last.TimeCreated.ToString('g')
            Message   = $msg
        }
    } | Sort-Object Count -Descending
}

# --- Main ---
$problems = Get-RecentProblemEvents -Hours $Hours
if (-not $problems) { Write-Host "No errors or warnings in the last $Hours hours."; return }

$system = @'
You are a Windows systems administrator reviewing event logs for an IT manager.
For each problem: explain in plain English what it means, say whether it is likely harmless noise or needs action, and give the next step.
Be brief. Do not invent details that are not in the events. If unsure, say so.
'@

$prompt = "Error and Warning events from the last $Hours hours, grouped by source and ID:`n`n" +
          ($problems | ConvertTo-Json -Depth 3)

Invoke-LocalLLM -Prompt $prompt -System $system -Model $Model