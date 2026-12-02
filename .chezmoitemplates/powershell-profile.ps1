# Shared by PowerShell 7 (Documents\PowerShell) and Windows PowerShell 5.1
# (Documents\WindowsPowerShell). Source: .chezmoitemplates/powershell-profile.ps1.

if ($env:TERM -ne 'dumb') {
    Invoke-Expression (&starship init powershell)
}

# direnv: load the .envrc of the current folder (cloud targets per repo).
# Git Bash for direnv comes from ~/.config/direnv/direnv.toml (bash_path).
# direnv finds its config and allow list under HOME, which Windows does not set.
# Git Bash sets HOME to the user folder; this gives PowerShell the same value.
# To test this profile from Git Bash, unset HOME first (env -u HOME pwsh ...),
# or Git Bash's HOME hides a failure here.
if (-not $env:HOME) { $env:HOME = $HOME }
if (Get-Command direnv -ErrorAction SilentlyContinue) {
    if ($PSVersionTable.PSVersion -ge [version]'7.2') {
        Invoke-Expression "$(direnv hook pwsh)"
        $direnvExport = (direnv export pwsh) -join [Environment]::NewLine
        if ($direnvExport) { Invoke-Expression $direnvExport }
        Remove-Variable direnvExport
    } else {
        # direnv's own hook needs PowerShell 7.2, and 5.1 has no folder-change
        # event. This hook runs direnv export json after each prompt, as direnv's
        # bash hook does. The prompt is drawn first, so it still sees the last
        # command's status.
        function global:Update-DirenvEnvironment {
            $exitCode = $global:LASTEXITCODE
            $json = (direnv export json) -join [Environment]::NewLine
            if ($json) {
                foreach ($var in (ConvertFrom-Json $json).PSObject.Properties) {
                    if ($null -eq $var.Value) { Remove-Item "Env:$($var.Name)" -ErrorAction SilentlyContinue }
                    else { Set-Item "Env:$($var.Name)" $var.Value }
                }
            }
            $global:LASTEXITCODE = $exitCode
        }
        $global:DirenvBasePrompt = $function:prompt
        function global:prompt {
            $text = & $global:DirenvBasePrompt
            Update-DirenvEnvironment
            $text
        }
        Update-DirenvEnvironment
    }
}
