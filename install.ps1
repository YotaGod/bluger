function Install-Bluger {
    [CmdletBinding()]
    param(
        [ValidateSet("project", "global")]
        [string]$Scope = "global",

        [ValidateSet("all", "codex", "claude", "antigravity", "cursor", "windsurf", "copilot", "cline", "gemini", "opencode", "universal", "every")]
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
  irm https://raw.githubusercontent.com/YotaGod/bluger/main/scripts/install.ps1 | iex
  install.ps1 [-Scope <project|global>] [-Agent <all|every|codex|claude|antigravity|cursor|windsurf|copilot|cline|gemini|opencode|universal>] [-Target <dir>] [-DryRun] [-Upgrade] [-Uninstall] [-Help]

Options:
  -Scope      Install into current project or user home (default: global)
  -Agent      Target AI agent directory (default: all; 'universal' = .agents; 'every' = all IDEs + all rule files)
  -Target     Install into a custom target directory (overrides -Agent)
  -DryRun     Show planned actions without writing files
  -Upgrade    Overwrite existing bluger skill files and clean stale files
  -Uninstall  Remove installed bluger skill files for selected scope/agent
  -Help       Show this help message

Repository:
  $RepoUrl
"@
        return
    }

    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    } catch {
        Write-Verbose "Unable to force TLS 1.2: $($_.Exception.Message)"
    }

    $Files = @(
        "SKILL.md",
        "references/root-cause-workflow.md",
        "references/stack-playbooks.md",
        "references/report-template.md",
        "references/zero-cli-prompt.md",
        "scripts/README.md",
        "scripts/redact.mjs",
        "scripts/next-report-path.mjs",
        "scripts/validate-report.mjs",
        "scripts/build-report.mjs",
        "scripts/mcp_server.mjs",
        "scripts/bluger_cli.py"
    )

    function Resolve-PSPathSafe {
        param([string]$RelOrAbs)
        return $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($RelOrAbs)
    }

    # Locate local skill source (supports running from repo root, scripts/, or piped via iex)
    $LocalSkillDir = $null
    if ($env:BLUGER_FORCE_REMOTE -ne "1") {
        $Candidates = @()
        if ($PSScriptRoot) {
            $Candidates += (Join-Path $PSScriptRoot "skills\bluger")
            $Candidates += (Join-Path (Split-Path -Parent $PSScriptRoot) "skills\bluger")
        }
        $Candidates += (Resolve-PSPathSafe ".\skills\bluger")
        foreach ($cand in $Candidates) {
            if ($cand -and (Test-Path (Join-Path $cand "SKILL.md"))) {
                $LocalSkillDir = $cand
                break
            }
        }
    }
    $UseLocal = [bool]$LocalSkillDir

    $Targets = @()
    if ($Target) {
        $Targets += $Target
    } elseif ($Scope -eq "project") {
        if ($Agent -eq "every") {
            $Targets += ".codex\skills\bluger", ".claude\skills\bluger", ".agent\skills\bluger", ".cursor\skills\bluger", ".windsurf\skills\bluger", ".github\skills\bluger", ".cline\skills\bluger", ".gemini\skills\bluger", ".opencode\skills\bluger", ".agents\skills\bluger"
        } elseif ($Agent -eq "all") {
            $Targets += ".agents\skills\bluger"
            if (Test-Path (Resolve-PSPathSafe ".codex")) { $Targets += ".codex\skills\bluger" }
            if (Test-Path (Resolve-PSPathSafe ".claude")) { $Targets += ".claude\skills\bluger" }
            if (Test-Path (Resolve-PSPathSafe ".agent")) { $Targets += ".agent\skills\bluger" }
            if ((Test-Path (Resolve-PSPathSafe ".cursor")) -or (Test-Path (Resolve-PSPathSafe ".cursorrules"))) { $Targets += ".cursor\skills\bluger" }
            if ((Test-Path (Resolve-PSPathSafe ".windsurf")) -or (Test-Path (Resolve-PSPathSafe ".windsurfrules"))) { $Targets += ".windsurf\skills\bluger" }
            if (Test-Path (Resolve-PSPathSafe ".github")) { $Targets += ".github\skills\bluger" }
            if ((Test-Path (Resolve-PSPathSafe ".cline")) -or (Test-Path (Resolve-PSPathSafe ".clinerules")) -or (Test-Path (Resolve-PSPathSafe ".roomodes"))) { $Targets += ".cline\skills\bluger" }
            if ((Test-Path (Resolve-PSPathSafe ".gemini")) -or (Test-Path (Resolve-PSPathSafe "GEMINI.md"))) { $Targets += ".gemini\skills\bluger" }
            if (Test-Path (Resolve-PSPathSafe ".opencode")) { $Targets += ".opencode\skills\bluger" }
        } else {
            if ($Agent -eq "codex") { $Targets += ".codex\skills\bluger" }
            if ($Agent -eq "claude") { $Targets += ".claude\skills\bluger" }
            if ($Agent -eq "antigravity") { $Targets += ".agent\skills\bluger" }
            if ($Agent -eq "cursor") { $Targets += ".cursor\skills\bluger" }
            if ($Agent -eq "windsurf") { $Targets += ".windsurf\skills\bluger" }
            if ($Agent -eq "copilot") { $Targets += ".github\skills\bluger" }
            if ($Agent -eq "cline") { $Targets += ".cline\skills\bluger" }
            if ($Agent -eq "gemini") { $Targets += ".gemini\skills\bluger" }
            if ($Agent -eq "opencode") { $Targets += ".opencode\skills\bluger" }
            if ($Agent -eq "universal") { $Targets += ".agents\skills\bluger" }
        }
    } else {
        $HomeDir = $env:USERPROFILE
        if ($Agent -in @("all", "every", "codex")) { $Targets += (Join-Path $HomeDir ".codex\skills\bluger") }
        if ($Agent -in @("all", "every", "claude")) { $Targets += (Join-Path $HomeDir ".claude\skills\bluger") }
        if ($Agent -in @("all", "every", "antigravity")) { $Targets += (Join-Path $HomeDir ".gemini\antigravity\skills\bluger") }
        if ($Agent -in @("all", "every", "cursor")) { $Targets += (Join-Path $HomeDir ".cursor\skills\bluger") }
        if ($Agent -in @("all", "every", "windsurf")) { $Targets += (Join-Path $HomeDir ".codeium\windsurf\skills\bluger") }
        if ($Agent -in @("all", "every", "copilot")) { $Targets += (Join-Path $HomeDir ".copilot\skills\bluger") }
        if ($Agent -in @("all", "every", "cline")) { $Targets += (Join-Path $HomeDir ".cline\skills\bluger") }
        if ($Agent -in @("all", "every", "gemini")) { $Targets += (Join-Path $HomeDir ".gemini\skills\bluger") }
        if ($Agent -in @("all", "every", "opencode")) { $Targets += (Join-Path $HomeDir ".config\opencode\skills\bluger") }
        if ($Agent -in @("all", "every", "universal")) { $Targets += (Join-Path $HomeDir ".agents\skills\bluger") }
    }

    function Write-PreservingEncoding {
        param([string]$FilePath, [string]$Content)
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
        $AbsPath = Resolve-PSPathSafe $FilePath
        if (-not (Test-Path $AbsPath)) { return }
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

        $StrippedFrontmatter = if ($FilePath -like "*bluger.mdc") { [regex]::Replace($Updated, "(?s)^---\r?\n.*?\r?\n---", "") } else { $Updated }
        if ($HasCreatedMarker -and [string]::IsNullOrWhiteSpace($StrippedFrontmatter)) {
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
        param([string]$FilePath, [string]$PathsText, [string]$Frontmatter = "")

        if ([string]::IsNullOrEmpty($PathsText)) {
            Remove-BlugerBlock -FilePath $FilePath
            return
        }

        $AbsPath = Resolve-PSPathSafe $FilePath
        $Exists = Test-Path $AbsPath
        $Raw = if ($Exists) { [System.IO.File]::ReadAllText($AbsPath) } else { "" }
        $CreatedLine = if ((-not $Exists) -or ($Raw -match [regex]::Escape("<!-- bluger:created -->"))) { "`n<!-- bluger:created -->" } else { "" }

        $Block = "<!-- bluger:start -->$CreatedLine`n" +
            "## bluger - Evidence-Based Root-Cause & Impact Tracing Skill`n" +
            "- Use the ``bluger`` skill ($PathsText) to investigate bugs, failed tests, and regressions across any language/framework using error logs, ``git diff`` (or recent files), data flow, and ``bluarc`` architecture maps, and save verified reports to ``blu-result/bluger/reports/debug (X).md``.`n" +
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
            $ParentDir = Split-Path -Parent $AbsPath
            if ($ParentDir -and (-not (Test-Path $ParentDir))) {
                New-Item -ItemType Directory -Path $ParentDir -Force | Out-Null
            }
            Write-PreservingEncoding -FilePath $AbsPath -Content ($Frontmatter + $Block + "`n")
        }
        Write-Output "  [ok] synced $FilePath"
    }

    function Get-InstalledAgentsMdPath {
        $Items = @()
        if (Test-Path (Resolve-PSPathSafe ".codex\skills\bluger\SKILL.md")) { $Items += '`.codex/skills/bluger/SKILL.md`' }
        if (Test-Path (Resolve-PSPathSafe ".agent\skills\bluger\SKILL.md")) { $Items += '`.agent/skills/bluger/SKILL.md`' }
        if (Test-Path (Resolve-PSPathSafe ".cursor\skills\bluger\SKILL.md")) { $Items += '`.cursor/skills/bluger/SKILL.md`' }
        if (Test-Path (Resolve-PSPathSafe ".windsurf\skills\bluger\SKILL.md")) { $Items += '`.windsurf/skills/bluger/SKILL.md`' }
        if (Test-Path (Resolve-PSPathSafe ".cline\skills\bluger\SKILL.md")) { $Items += '`.cline/skills/bluger/SKILL.md`' }
        if (Test-Path (Resolve-PSPathSafe ".opencode\skills\bluger\SKILL.md")) { $Items += '`.opencode/skills/bluger/SKILL.md`' }
        if (Test-Path (Resolve-PSPathSafe ".agents\skills\bluger\SKILL.md")) { $Items += '`.agents/skills/bluger/SKILL.md`' }
        return ($Items -join ", ")
    }

    function Test-BlugerOwnedDir {
        param([string]$Dir)
        $AbsDir = Resolve-PSPathSafe $Dir
        $SkillFile = Join-Path $AbsDir "SKILL.md"
        if (-not (Test-Path $SkillFile)) { return $false }
        $Raw = [System.IO.File]::ReadAllText($SkillFile)
        return ($Raw -match '(?m)^name:\s*bluger\s*$')
    }

    function Test-DirHasEntry {
        param([string]$Dir)
        $AbsDir = Resolve-PSPathSafe $Dir
        if (-not (Test-Path $AbsDir)) { return $false }
        return ((Get-ChildItem -Path $AbsDir -Force | Measure-Object).Count -gt 0)
    }

    if ($Uninstall) {
        foreach ($TargetDir in $Targets) {
            $AbsTarget = Resolve-PSPathSafe $TargetDir
            Write-Output "Uninstalling bluger -> $TargetDir"
            if ((Test-Path $AbsTarget) -and (-not (Test-Path $AbsTarget -PathType Container))) {
                throw "Refusing to remove '$TargetDir' because it is not a directory."
            }
            if (-not (Test-Path $AbsTarget)) {
                Write-Output "  [skip] $TargetDir does not exist"
                continue
            }
            if ((Test-DirHasEntry -Dir $AbsTarget) -and (-not (Test-BlugerOwnedDir -Dir $AbsTarget))) {
                throw "Refusing to remove non-empty directory '$TargetDir' not owned by bluger."
            }
            if ($DryRun) {
                Write-Output "  [dry-run] remove $TargetDir"
                continue
            }
            Remove-Item -Path $AbsTarget -Recurse -Force
            Write-Output "  [ok] removed $TargetDir"
        }

        if ($Scope -eq "project" -and (-not $Target)) {
            $AgentsPaths = Get-InstalledAgentsMdPath
            $ClaudePaths = if (Test-Path (Resolve-PSPathSafe ".claude\skills\bluger\SKILL.md")) { '`.claude/skills/bluger/SKILL.md`' } else { "" }
            $CopilotPaths = if (Test-Path (Resolve-PSPathSafe ".github\skills\bluger\SKILL.md")) { '`.github/skills/bluger/SKILL.md`' } else { "" }
            $CursorPaths = if (Test-Path (Resolve-PSPathSafe ".cursor\skills\bluger\SKILL.md")) { '`.cursor/skills/bluger/SKILL.md`' } else { "" }
            $WindsurfPaths = if (Test-Path (Resolve-PSPathSafe ".windsurf\skills\bluger\SKILL.md")) { '`.windsurf/skills/bluger/SKILL.md`' } else { "" }
            $ClinePaths = if (Test-Path (Resolve-PSPathSafe ".cline\skills\bluger\SKILL.md")) { '`.cline/skills/bluger/SKILL.md`' } else { "" }
            $GeminiPaths = if ((Test-Path (Resolve-PSPathSafe ".gemini\skills\bluger\SKILL.md")) -or (Test-Path (Resolve-PSPathSafe ".agent\skills\bluger\SKILL.md"))) { '`.gemini/skills/bluger/SKILL.md`' } else { "" }

            Sync-BlugerInstructionFile -FilePath "AGENTS.md" -PathsText $AgentsPaths
            Sync-BlugerInstructionFile -FilePath "CLAUDE.md" -PathsText $ClaudePaths
            Sync-BlugerInstructionFile -FilePath ".github\copilot-instructions.md" -PathsText $CopilotPaths
            Sync-BlugerInstructionFile -FilePath ".cursor\rules\bluger.mdc" -PathsText $CursorPaths
            Sync-BlugerInstructionFile -FilePath ".windsurfrules" -PathsText $WindsurfPaths
            Sync-BlugerInstructionFile -FilePath ".clinerules" -PathsText $ClinePaths
            Sync-BlugerInstructionFile -FilePath "GEMINI.md" -PathsText $GeminiPaths
        }

        Write-Output "Done ($RepoUrl)."
        return
    }

    foreach ($TargetDir in $Targets) {
        $AbsTarget = Resolve-PSPathSafe $TargetDir
        Write-Output "Installing bluger -> $TargetDir"

        if ((Test-Path $AbsTarget) -and (-not (Test-Path $AbsTarget -PathType Container))) {
            throw "Target '$TargetDir' exists and is not a directory."
        }

        if ((Test-BlugerOwnedDir -Dir $AbsTarget) -and (-not $Upgrade)) {
            Write-Output "  [skip] $TargetDir\SKILL.md already exists (use -Upgrade to overwrite)"
            continue
        }

        if ((Test-DirHasEntry -Dir $AbsTarget) -and (-not (Test-BlugerOwnedDir -Dir $AbsTarget))) {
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

            $HadExisting = Test-Path $AbsTarget
            if ($HadExisting) {
                New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
                Get-ChildItem -Path $AbsTarget -Force | Copy-Item -Destination $BackupDir -Recurse -Force
                Remove-Item -Path $AbsTarget -Recurse -Force
            }

            try {
                New-Item -ItemType Directory -Path $AbsTarget -Force | Out-Null
                Get-ChildItem -Path $StagingDir -Force | Copy-Item -Destination $AbsTarget -Recurse -Force
            } catch {
                if (Test-Path $AbsTarget) { Remove-Item -Path $AbsTarget -Recurse -Force -ErrorAction SilentlyContinue }
                if ($HadExisting -and (Test-Path $BackupDir)) {
                    New-Item -ItemType Directory -Path $AbsTarget -Force | Out-Null
                    Get-ChildItem -Path $BackupDir -Force | Copy-Item -Destination $AbsTarget -Recurse -Force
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
        $CursorMdcHeader = "---`ndescription: bluger evidence-based root-cause debugging rules`nglobs:`nalwaysApply: true`n---`n`n"
        $AgentsPaths = Get-InstalledAgentsMdPath
        $ClaudePaths = if (Test-Path (Resolve-PSPathSafe ".claude\skills\bluger\SKILL.md")) { '`.claude/skills/bluger/SKILL.md`' } else { "" }
        $CopilotPaths = if (Test-Path (Resolve-PSPathSafe ".github\skills\bluger\SKILL.md")) { '`.github/skills/bluger/SKILL.md`' } else { "" }
        $CursorPaths = if (Test-Path (Resolve-PSPathSafe ".cursor\skills\bluger\SKILL.md")) { '`.cursor/skills/bluger/SKILL.md`' } elseif ($Agent -eq "every") { '`.agents/skills/bluger/SKILL.md`' } else { "" }
        $WindsurfPaths = if (Test-Path (Resolve-PSPathSafe ".windsurf\skills\bluger\SKILL.md")) { '`.windsurf/skills/bluger/SKILL.md`' } elseif ($Agent -eq "every") { '`.agents/skills/bluger/SKILL.md`' } else { "" }
        $ClinePaths = if (Test-Path (Resolve-PSPathSafe ".cline\skills\bluger\SKILL.md")) { '`.cline/skills/bluger/SKILL.md`' } elseif ($Agent -eq "every") { '`.agents/skills/bluger/SKILL.md`' } else { "" }
        $GeminiPaths = if (Test-Path (Resolve-PSPathSafe ".gemini\skills\bluger\SKILL.md")) { '`.gemini/skills/bluger/SKILL.md`' } elseif (Test-Path (Resolve-PSPathSafe ".agent\skills\bluger\SKILL.md")) { '`.agent/skills/bluger/SKILL.md`' } elseif ($Agent -eq "every") { '`.agents/skills/bluger/SKILL.md`' } else { "" }

        if ($AgentsPaths -or (Test-Path (Resolve-PSPathSafe "AGENTS.md"))) {
            Sync-BlugerInstructionFile -FilePath "AGENTS.md" -PathsText $AgentsPaths
        }
        if ($ClaudePaths -or (Test-Path (Resolve-PSPathSafe "CLAUDE.md"))) {
            Sync-BlugerInstructionFile -FilePath "CLAUDE.md" -PathsText $ClaudePaths
        }
        if ($CopilotPaths -or (Test-Path (Resolve-PSPathSafe ".github\copilot-instructions.md"))) {
            Sync-BlugerInstructionFile -FilePath ".github\copilot-instructions.md" -PathsText $CopilotPaths
        }
        if ($CursorPaths -or (Test-Path (Resolve-PSPathSafe ".cursor\rules\bluger.mdc"))) {
            Sync-BlugerInstructionFile -FilePath ".cursor\rules\bluger.mdc" -PathsText $CursorPaths -Frontmatter $CursorMdcHeader
        }
        if ($WindsurfPaths -or (Test-Path (Resolve-PSPathSafe ".windsurfrules"))) {
            Sync-BlugerInstructionFile -FilePath ".windsurfrules" -PathsText $WindsurfPaths
        }
        if ($ClinePaths -or (Test-Path (Resolve-PSPathSafe ".clinerules"))) {
            Sync-BlugerInstructionFile -FilePath ".clinerules" -PathsText $ClinePaths
        }
        if ($GeminiPaths -or (Test-Path (Resolve-PSPathSafe "GEMINI.md"))) {
            Sync-BlugerInstructionFile -FilePath "GEMINI.md" -PathsText $GeminiPaths
        }
    }

    Write-Output "Done ($RepoUrl)."
}

Install-Bluger @args
