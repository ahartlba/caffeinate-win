# uninstall.ps1 - removes caffeinate-win for the current user
#
#   irm https://raw.githubusercontent.com/ahartlba/caffeinate-win/main/uninstall.ps1 | iex
#
# or:   powershell -ExecutionPolicy Bypass -File "$env:LOCALAPPDATA\Programs\caffeinate-win\uninstall.ps1"

& {
    $ErrorActionPreference = 'Stop'
    $installDir = Join-Path $env:LOCALAPPDATA 'Programs\caffeinate-win'

    $key  = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment', $true)
    $path = [string]$key.GetValue('Path', '', 'DoNotExpandEnvironmentNames')
    $parts = @($path -split ';' | Where-Object { $_ })
    if ($parts -contains $installDir) {
        $key.SetValue('Path', (($parts | Where-Object { $_ -ne $installDir }) -join ';'), 'ExpandString')
        Write-Host 'Removed from your user PATH.'
    }
    $key.Close()
    $env:Path = (($env:Path -split ';') | Where-Object { $_ -and $_ -ne $installDir }) -join ';'

    if (Test-Path $installDir) {
        # If we are running from inside the install folder, delete it once we exit.
        if ($PSScriptRoot -and ($PSScriptRoot -eq $installDir)) {
            Start-Process cmd.exe -WindowStyle Hidden -ArgumentList '/c', "timeout /t 2 >nul & rmdir /s /q `"$installDir`""
        } else {
            Remove-Item -Recurse -Force $installDir
        }
        Write-Host "Removed $installDir"
    }
    Write-Host 'caffeinate-win is uninstalled.'
}
