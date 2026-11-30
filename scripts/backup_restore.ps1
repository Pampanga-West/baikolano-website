<#
.SYNOPSIS
    Baikolano Empire - Database Backup & Restore Automation (PowerShell)
    Task ID: S3-DBA-07 (Database backup and restore script and documentation)
    Author: Joe Andre Roja (DB Admin)

.DESCRIPTION
    Automated database backup, verification, and restoration script for Windows
    environments using the Node.js backup-restore engine.

.EXAMPLE
    .\scripts\backup_restore.ps1 status
    .\scripts\backup_restore.ps1 backup -Format sql
    .\scripts\backup_restore.ps1 verify -Path backups\backup_xxx.json
    .\scripts\backup_restore.ps1 restore -Path backups\backup_xxx.json -DryRun
#>

param(
    [Parameter(Position=0)]
    [ValidateSet("status", "backup", "verify", "restore", "help")]
    [string]$Action = "status",

    [Parameter(Position=1)]
    [string]$Path = "",

    [string]$Format = "sql",
    [switch]$DryRun
)

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectRoot = Split-Path -Parent $ScriptDir
$BackupDir = Join-Path $ProjectRoot "backups"
$EngineScript = Join-Path $ScriptDir "backup-restore.js"

if (-not (Test-Path $BackupDir)) {
    New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
}

switch ($Action) {
    "status" {
        node $EngineScript status
    }
    "backup" {
        node $EngineScript backup "--format=$Format" "--out=$BackupDir"
    }
    "verify" {
        if ([string]::IsNullOrWhiteSpace($Path)) {
            Write-Error "Please specify the -Path of the backup file to verify."
            exit 1
        }
        node $EngineScript verify $Path
    }
    "restore" {
        if ([string]::IsNullOrWhiteSpace($Path)) {
            Write-Error "Please specify the -Path of the backup file to restore."
            exit 1
        }
        if ($DryRun) {
            node $EngineScript restore $Path --dry-run
        } else {
            node $EngineScript restore $Path
        }
    }
    Default {
        Write-Host "Baikolano ERP - Database Backup & Restore Utility (PowerShell)"
        Write-Host "Usage:"
        Write-Host "  .\scripts\backup_restore.ps1 status"
        Write-Host "  .\scripts\backup_restore.ps1 backup [-Format sql|json]"
        Write-Host "  .\scripts\backup_restore.ps1 verify -Path <backup-file>"
        Write-Host "  .\scripts\backup_restore.ps1 restore -Path <backup-file> [-DryRun]"
    }
}
