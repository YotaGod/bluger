[CmdletBinding()]
param(
    [ValidateSet("project", "global")]
    [string]$Scope = "global",

    [ValidateSet("all", "codex", "claude", "antigravity", "opencode", "universal")]
    [string]$Agent = "all",

    [string]$Target = "",

    [switch]$DryRun,
    [switch]$Upgrade,
    [switch]$Uninstall,
    [switch]$Help
)

$ErrorActionPreference = "Stop"

$RepoUrl = "https://github.com/YotaGod/bluger"
$RepoRawBase = if ($env:BLUGER_RAW_BASE) { $env:BLUGER_RAW_BASE } else { "https://raw.githubusercontent.com/YotaGod/bluger/main" }

if ($Help) {
    Write-Output @"
bluger installer (Windows PowerShell)

Usage:
  install.ps1 [-Scope <project|global>] [-Agent <all|codex|claude|antigravity|opencode|universal>] [-Target <dir>] [-DryRun] [-Upgrade] [-Uninstall] [-Help]

Options:
  -Scope      Install into current project or user home (default: global)
  -Agent      Target AI agent directory (default: all)
  -Target     Install into a custom target directory (overrides -Agent)
  -DryRun     Show planned actions without writing files
  -Upgrade    Overwrite existing bluger skill files and clean stale files
  -Uninstall  Remove installed bluger skill files for selected scope/agent
  -Help       Show this help message

Repository:
  $RepoUrl
"@
    exit 0
}

try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
} catch {
    Write-Verbose "Unable to force TLS 1.2: $($_.Exception.Message)"
}

$Files = @(
    "SKILL.md",
    "references/root-cause-workflow.md",
    "references/report-template.md"
)

$ScriptDir = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
$LocalSkillDir = Join-Path (Split-Path -Parent $ScriptDir) "skills\bluger"
$UseLocal = ($env:BLUGER_FORCE_REMOTE -ne "1") -and (Test-Path (Join-Path $LocalSkillDir "SKILL.md"))

$Targets = @()
if ($Target) {
    $Targets += $Target
} elseif ($Scope -eq "project") {
    if ($Agent -eq "all" -or $Agent -eq "codex") { $Targets += ".codex\skills\bluger" }
    if ($Agent -eq "all" -or $Agent -eq "claude") { $Targets += ".claude\skills\bluger" }
    if ($Agent -eq "all" -or $Agent -eq "antigravity") { $Targets += ".agent\skills\bluger" }
    if ($Agent -eq "all" -or $Agent -eq "opencode") { $Targets += ".opencode\skills\bluger" }
    if ($Agent -eq "all" -or $Agent -eq "universal") { $Targets += ".agents\skills\bluger" }
} else {
    $HomeDir = $env:USERPROFILE
    if ($Agent -eq "all" -or $Agent -eq "codex") { $Targets += (Join-Path $HomeDir ".codex\skills\bluger") }
    if ($Agent -eq "all" -or $Agent -eq "claude") { $Targets += (Join-Path $HomeDir ".claude\skills\bluger") }
    if ($Agent -eq "all" -or $Agent -eq "antigravity") { $Targets += (Join-Path $HomeDir ".gemini\antigravity\skills\bluger") }
    if ($Agent -eq "all" -or $Agent -eq "opencode") { $Targets += (Join-Path $HomeDir ".config\opencode\skills\bluger") }
    if ($Agent -eq "all" -or $Agent -eq "universal") { $Targets += (Join-Path $HomeDir ".agents\skills\bluger") }
}

function Write-PreservingEncoding {
    param(
        [string]$FilePath,
        [string]$Content
    )
    $UseBom = $false
    if (Test-Path $FilePath) {
        $Bytes = [System.IO.File]::ReadAllBytes($FilePath)
        if ($Bytes.Length -ge 3 -and $Bytes[0] -eq 0xEF -and $Bytes[1] -eq 0xBB -and $Bytes[2] -eq 0xBF) {
            $UseBom = $true
        }
    }
    $Encoding = [System.Text.UTF8Encoding]::new($UseBom)
    [System.IO.File]::WriteAllText($FilePath, $Content, $Encoding)
}

function Remove-BlugerBlock {
    [CmdletBinding(SupportsShouldProcess = $true)]
    param([string]$FilePath)

    if (-not (Test-Path $FilePath)) { return }
    $AbsPath = (Resolve-Path $FilePath).Path
    $Raw = [System.IO.File]::ReadAllText($AbsPath)
    if ($Raw -notmatch [regex]::Escape("<!-- bluger:start -->")) { return }

    if ($DryRun) {
        Write-Output "  [dry-run] remove bluger block from $FilePath"
        return
    }

    $HasCreatedMarker = $Raw -match [regex]::Escape("<!-- bluger:created -->")
    if ($Raw -match "(?s)^<!-- bluger:start -->") {
        $Updated = [regex]::Replace($Raw, "(?s)^<!-- bluger:start -->.*?<!-- bluger:end -->(\r?\n)?", "")
    } else {
        $Updated = [regex]::Replace($Raw, "(?s)\r?\n<!-- bluger:start -->.*?<!-- bluger:end -->", "")
    }

    if ($HasCreatedMarker -and [string]::IsNullOrWhiteSpace($Updated)) {
        if ($PSCmdlet.ShouldProcess($FilePath, "Remove installer-created instruction file")) {
            Remove-Item -Path $AbsPath -Force
            Write-Output "  [ok] removed installer-created $FilePath"
        }
        return
    }

    if ($PSCmdlet.ShouldProcess($FilePath, "Remove bluger block")) {
        Write-PreservingEncoding -FilePath $AbsPath -Content $Updated
        Write-Output "  [ok] removed bluger block from $FilePath"
    }
}

function Sync-BlugerInstructionFile {
    param(
        [string]$FilePath,
        [string]$PathsText
    )

    if ([string]::IsNullOrEmpty($PathsText)) {
        Remove-BlugerBlock -FilePath $FilePath
        return
    }

    $Exists = Test-Path $FilePath
    $AbsPath = if ($Exists) { (Resolve-Path $FilePath).Path } else { Join-Path (Get-Location).Path $FilePath }
    $Raw = if ($Exists) { [System.IO.File]::ReadAllText($AbsPath) } else { "" }
    $CreatedLine = if ((-not $Exists) -or ($Raw -match [regex]::Escape("<!-- bluger:created -->"))) { "`n<!-- bluger:created -->" } else { "" }

    $Block = "<!-- bluger:start -->$CreatedLine`n" +
        "## bluger — Evidence-Based Root-Cause & Impact Tracing Skill`n" +
        "- Use the ``bluger`` skill ($PathsText) to investigate bugs, failed tests, and regressions using error logs, ``git diff``, data flow, and ``bluarc`` architecture maps, and save verified reports to ``blu-result/bluger/reports/debug (X).md``.`n" +
        "- Always cite ``file:line`` evidence, apply minimal targeted fixes without breaking unrelated features, and re-run failing scenarios honestly.`n" +
        "<!-- bluger:end -->"

    if ($DryRun) {
        Write-Output "  [dry-run] sync bluger block in $FilePath ($PathsText)"
        return
    }

    if ($Exists) {
        if ($Raw -match [regex]::Escape("<!-- bluger:start -->")) {
            $Updated = [regex]::Replace($Raw, "(?s)<!-- bluger:start -->.*?<!-- bluger:end -->", $Block)
            Write-PreservingEncoding -FilePath $AbsPath -Content $Updated
        } else {
            $Sep = if ($Raw.EndsWith("`n")) { "`n" } else { "`n`n" }
            Write-PreservingEncoding -FilePath $AbsPath -Content ($Raw + $Sep + $Block + "`n")
        }
    } else {
        Write-PreservingEncoding -FilePath $AbsPath -Content ($Block + "`n")
    }
    Write-Output "  [ok] synced $FilePath"
}

function Get-InstalledAgentsMdPath {
    $Items = @()
    if (Test-Path ".codex\skills\bluger\SKILL.md") { $Items += '`.codex/skills/bluger/SKILL.md`' }
    if (Test-Path ".agent\skills\bluger\SKILL.md") { $Items += '`.agent/skills/bluger/SKILL.md`' }
    if (Test-Path ".opencode\skills\bluger\SKILL.md") { $Items += '`.opencode/skills/bluger/SKILL.md`' }
    if (Test-Path ".agents\skills\bluger\SKILL.md") { $Items += '`.agents/skills/bluger/SKILL.md`' }
    return ($Items -join ", ")
}

function Get-InstalledClaudeMdPath {
    if (Test-Path ".claude\skills\bluger\SKILL.md") {
        return '`.claude/skills/bluger/SKILL.md`'
    }
    return ""
}

function Test-BlugerOwnedDir {
    param([string]$Dir)
    $SkillFile = Join-Path $Dir "SKILL.md"
    if (-not (Test-Path $SkillFile)) { return $false }
    $Raw = [System.IO.File]::ReadAllText((Resolve-Path $SkillFile).Path)
    return ($Raw -match '(?m)^name:\s*bluger\s*$')
}

function Test-DirHasEntry {
    param([string]$Dir)
    if (-not (Test-Path $Dir)) { return $false }
    return ((Get-ChildItem -Path $Dir -Force | Measure-Object).Count -gt 0)
}

if ($Uninstall) {
    foreach ($TargetDir in $Targets) {
        Write-Output "Uninstalling bluger -> $TargetDir"
        if ((Test-Path $TargetDir) -and (-not (Test-Path $TargetDir -PathType Container))) {
            throw "Refusing to remove '$TargetDir' because it is not a directory."
        }
        if (-not (Test-Path $TargetDir)) {
            Write-Output "  [skip] $TargetDir does not exist"
            continue
        }
        if ((Test-DirHasEntry -Dir $TargetDir) -and (-not (Test-BlugerOwnedDir -Dir $TargetDir))) {
            throw "Refusing to remove non-empty directory '$TargetDir' not owned by bluger."
        }
        if ($DryRun) {
            Write-Output "  [dry-run] remove $TargetDir"
            continue
        }
        Remove-Item -Path $TargetDir -Recurse -Force
        Write-Output "  [ok] removed $TargetDir"
    }

    if ($Scope -eq "project" -and (-not $Target)) {
        $AgentsPaths = Get-InstalledAgentsMdPath
        $ClaudePaths = Get-InstalledClaudeMdPath
        if ($AgentsPaths -or (Test-Path "AGENTS.md")) {
            Sync-BlugerInstructionFile -FilePath "AGENTS.md" -PathsText $AgentsPaths
        }
        if ($ClaudePaths -or (Test-Path "CLAUDE.md")) {
            Sync-BlugerInstructionFile -FilePath "CLAUDE.md" -PathsText $ClaudePaths
        }
    }

    Write-Output "Done ($RepoUrl)."
    exit 0
}

foreach ($TargetDir in $Targets) {
    Write-Output "Installing bluger -> $TargetDir"

    if ((Test-Path $TargetDir) -and (-not (Test-Path $TargetDir -PathType Container))) {
        throw "Target '$TargetDir' exists and is not a directory."
    }

    if ((Test-BlugerOwnedDir -Dir $TargetDir) -and (-not $Upgrade)) {
        Write-Output "  [skip] $TargetDir\SKILL.md already exists (use -Upgrade to overwrite)"
        continue
    }

    if ((Test-DirHasEntry -Dir $TargetDir) -and (-not (Test-BlugerOwnedDir -Dir $TargetDir))) {
        throw "Refusing to overwrite non-empty directory '$TargetDir' not owned by bluger."
    }

    if ($DryRun) {
        foreach ($RelFile in $Files) {
            $DestFile = Join-Path $TargetDir ($RelFile -replace "/", "\")
            Write-Output "  [dry-run] write $DestFile"
        }
        continue
    }

    $StagingDir = Join-Path ([System.IO.Path]::GetTempPath()) ("bluger-stage-" + [guid]::NewGuid().ToString("N"))
    $BackupDir = Join-Path ([System.IO.Path]::GetTempPath()) ("bluger-backup-" + [guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Path $StagingDir -Force | Out-Null

    try {
        foreach ($RelFile in $Files) {
            $StageFile = Join-Path $StagingDir ($RelFile -replace "/", "\")
            $StageParent = Split-Path -Parent $StageFile
            if (-not (Test-Path $StageParent)) {
                New-Item -ItemType Directory -Path $StageParent -Force | Out-Null
            }

            if ($UseLocal) {
                $SrcFile = Join-Path $LocalSkillDir ($RelFile -replace "/", "\")
                Copy-Item -Path $SrcFile -Destination $StageFile -Force
            } else {
                $Url = "$RepoRawBase/skills/bluger/$RelFile"
                Invoke-WebRequest -Uri $Url -OutFile $StageFile -UseBasicParsing
            }

            if (-not (Test-Path $StageFile) -or ((Get-Item $StageFile).Length -eq 0)) {
                throw "Staged file missing or empty: $RelFile"
            }
        }

        if (-not (Test-Path (Join-Path $StagingDir "SKILL.md"))) {
            throw "Staged SKILL.md verification failed"
        }

        $HadExisting = Test-Path $TargetDir
        if ($HadExisting) {
            New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
            Get-ChildItem -Path $TargetDir -Force | Copy-Item -Destination $BackupDir -Recurse -Force
            Remove-Item -Path $TargetDir -Recurse -Force
        }

        try {
            New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
            Get-ChildItem -Path $StagingDir -Force | Copy-Item -Destination $TargetDir -Recurse -Force
        } catch {
            if (Test-Path $TargetDir) { Remove-Item -Path $TargetDir -Recurse -Force -ErrorAction SilentlyContinue }
            if ($HadExisting -and (Test-Path $BackupDir)) {
                New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
                Get-ChildItem -Path $BackupDir -Force | Copy-Item -Destination $TargetDir -Recurse -Force
            }
            throw
        }

        foreach ($RelFile in $Files) {
            $DestFile = Join-Path $TargetDir ($RelFile -replace "/", "\")
            Write-Output "  [ok] $DestFile"
        }
    } finally {
        if (Test-Path $StagingDir) { Remove-Item -Path $StagingDir -Recurse -Force -ErrorAction SilentlyContinue }
        if (Test-Path $BackupDir) { Remove-Item -Path $BackupDir -Recurse -Force -ErrorAction SilentlyContinue }
    }
}

if ($Scope -eq "project" -and (-not $Target)) {
    Write-Output "Syncing project agent instruction files..."
    $AgentsPaths = Get-InstalledAgentsMdPath
    $ClaudePaths = Get-InstalledClaudeMdPath
    if ($AgentsPaths -or (Test-Path "AGENTS.md")) {
        Sync-BlugerInstructionFile -FilePath "AGENTS.md" -PathsText $AgentsPaths
    }
    if ($ClaudePaths -or (Test-Path "CLAUDE.md")) {
        Sync-BlugerInstructionFile -FilePath "CLAUDE.md" -PathsText $ClaudePaths
    }
}

Write-Output "Done ($RepoUrl)."
