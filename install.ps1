# install.ps1 - installs caffeinate-win for the current user (no admin needed)
#
#   irm https://raw.githubusercontent.com/ahartlba/caffeinate-win/main/install.ps1 | iex
#
# or, from a clone:   powershell -ExecutionPolicy Bypass -File .\install.ps1

& {
    $ErrorActionPreference = 'Stop'

    $repoRaw    = 'https://raw.githubusercontent.com/ahartlba/caffeinate-win/main'
    $installDir = Join-Path $env:LOCALAPPDATA 'Programs\caffeinate-win'
    $files      = @('caffeinate.cmd', 'lib/caffeinate.ps1', 'uninstall.ps1')

    Write-Host "Installing caffeinate-win to $installDir"
    New-Item -ItemType Directory -Force -Path (Join-Path $installDir 'lib') | Out-Null

    # Copy from a local clone if we are running from one, otherwise download.
    $localRoot = $PSScriptRoot
    $fromClone = $localRoot -and (Test-Path (Join-Path $localRoot 'lib\caffeinate.ps1'))

    foreach ($f in $files) {
        $dest = Join-Path $installDir ($f -replace '/', '\')
        if ($fromClone) {
            Copy-Item -Force (Join-Path $localRoot ($f -replace '/', '\')) $dest
        } else {
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            Invoke-WebRequest -UseBasicParsing -Uri "$repoRaw/$f" -OutFile $dest
        }
    }

    # Add the install folder to the user PATH, keeping %VARIABLES% unexpanded.
    $key  = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment', $true)
    $path = [string]$key.GetValue('Path', '', 'DoNotExpandEnvironmentNames')
    $parts = @($path -split ';' | Where-Object { $_ })
    if ($parts -notcontains $installDir) {
        $key.SetValue('Path', (($parts + $installDir) -join ';'), 'ExpandString')
        Write-Host 'Added to your user PATH.'

        # Tell Explorer and new terminals that the environment changed.
        if (-not ('CaffeinateWin.Env' -as [type])) {
            Add-Type -Namespace CaffeinateWin -Name Env -MemberDefinition @'
[DllImport("user32.dll", CharSet = CharSet.Unicode)]
public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint Msg, UIntPtr wParam,
    string lParam, uint fuFlags, uint uTimeout, out UIntPtr lpdwResult);
'@
        }
        $r = [UIntPtr]::Zero
        [void][CaffeinateWin.Env]::SendMessageTimeout([IntPtr]0xffff, 0x1A, [UIntPtr]::Zero,
            'Environment', 2, 5000, [ref]$r)
    }
    $key.Close()

    # Make it usable in this terminal right away too.
    if (($env:Path -split ';') -notcontains $installDir) { $env:Path += ";$installDir" }

    Write-Host ''
    Write-Host 'Done. Try:  caffeinate -h'
    Write-Host 'Other terminals that were already open need a restart to see it.'
}
