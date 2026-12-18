# caffeinate.ps1 - macOS-style caffeinate for Windows
# https://github.com/ahartlba/caffeinate-win

$Version = '1.0.0'

$Usage = @'
usage: caffeinate [-dimsu] [-t timeout] [-w pid] [command [arguments...]]

  -d          prevent the display from sleeping
  -i          prevent the system from idle sleeping (default)
  -m          accepted for compatibility; no effect on Windows
  -s          prevent the system from sleeping; only while on AC power
  -u          declare that the user is active (turns the display on);
              lasts 5 seconds unless -t is given
  -t timeout  keep the assertion for <timeout> seconds
  -w pid      keep the assertion until the process <pid> exits
  -h          show this help
  -v          show the version

With a command, the assertion is held until the command exits.
Without a command, -t or -w, it is held until you press Ctrl+C.
'@

# A background thread holds the sleep block and re-checks the power source every
# few seconds, so -s stops applying when the machine goes on battery and applies
# again when it is plugged back in. Windows drops the block when the process exits.
Add-Type -Namespace CaffeinateWin -Name Power -UsingNamespace System.Threading -MemberDefinition @'
[DllImport("kernel32.dll")]
public static extern uint SetThreadExecutionState(uint esFlags);

[StructLayout(LayoutKind.Sequential)]
public struct SYSTEM_POWER_STATUS {
    public byte ACLineStatus;
    public byte BatteryFlag;
    public byte BatteryLifePercent;
    public byte SystemStatusFlag;
    public int BatteryLifeTime;
    public int BatteryFullLifeTime;
}

[DllImport("kernel32.dll")]
public static extern bool GetSystemPowerStatus(out SYSTEM_POWER_STATUS status);

// ACLineStatus: 0 = battery, 1 = AC, 255 = unknown (treated as AC, e.g. desktops).
public static bool OnBattery() {
    SYSTEM_POWER_STATUS s;
    return GetSystemPowerStatus(out s) && s.ACLineStatus == 0;
}

private const uint ES_CONTINUOUS = 0x80000000;
private const uint ES_SYSTEM_REQUIRED = 0x00000001;
private const uint ES_DISPLAY_REQUIRED = 0x00000002;

private static volatile bool stop;
private static Thread worker;

public static void Hold(bool display, bool idle, bool system) {
    stop = false;
    worker = new Thread(() => {
        while (!stop) {
            uint f = ES_CONTINUOUS;
            if (display) f |= ES_DISPLAY_REQUIRED;
            if (idle || (system && !OnBattery())) f |= ES_SYSTEM_REQUIRED;
            SetThreadExecutionState(f);
            for (int i = 0; i < 50 && !stop; i++) Thread.Sleep(100);
        }
        SetThreadExecutionState(ES_CONTINUOUS);
    });
    worker.IsBackground = true;
    worker.Start();
}

public static void Release() {
    stop = true;
    if (worker != null) worker.Join(2000);
}
'@

function Fail([string]$msg) {
    [Console]::Error.WriteLine("caffeinate: $msg")
    [Console]::Error.WriteLine($Usage)
    exit 1
}

$display = $false; $idle = $false; $system = $false; $user = $false
$timeout = $null; $waitPid = $null; $cmd = @(); $code = 0

# Parse arguments; combined flags like -dims or -it 3600 are allowed.
$i = 0
while ($i -lt $args.Count) {
    $a = [string]$args[$i]
    if ($a -in @('-h', '--help', '/?')) { Write-Output $Usage; exit 0 }
    if ($a -in @('-v', '--version'))    { Write-Output "caffeinate-win $Version"; exit 0 }
    if ($a -match '^-[dimsutw]+$') {
        foreach ($c in $a.Substring(1).ToCharArray()) {
            switch ($c) {
                'd' { $display = $true }
                'i' { $idle = $true }
                's' { $system = $true }
                'm' { }
                'u' { $user = $true }
                't' {
                    $i++
                    if ($i -ge $args.Count -or "$($args[$i])" -notmatch '^\d+$') { Fail '-t needs a number of seconds' }
                    $timeout = [int]$args[$i]
                }
                'w' {
                    $i++
                    if ($i -ge $args.Count -or "$($args[$i])" -notmatch '^\d+$') { Fail '-w needs a process id' }
                    $waitPid = [int]$args[$i]
                }
            }
        }
        $i++
    } elseif ($a.StartsWith('-')) {
        Fail "unknown option '$a'"
    } else {
        $cmd = @($args[$i..($args.Count - 1)])
        break
    }
}

if ($user) {
    $display = $true; $idle = $true
    if (-not $timeout) { $timeout = 5 }
}
# Like macOS: with no assertion flag at all, prevent idle sleep.
if (-not ($display -or $idle -or $system)) { $idle = $true }

if ($waitPid -and -not (Get-Process -Id $waitPid -ErrorAction SilentlyContinue)) {
    Fail "no process with id $waitPid"
}

[CaffeinateWin.Power]::Hold($display, $idle, $system)
try {
    if ($cmd.Count -gt 0) {
        $rest = @($cmd | Select-Object -Skip 1)
        & $cmd[0] @rest
        $code = $LASTEXITCODE
    } elseif ($waitPid) {
        try {
            if ($timeout) { Wait-Process -Id $waitPid -Timeout $timeout -ErrorAction Stop }
            else          { Wait-Process -Id $waitPid -ErrorAction Stop }
        } catch { }
    } elseif ($timeout) {
        Start-Sleep -Seconds $timeout
    } else {
        while ($true) { Start-Sleep -Seconds 3600 }
    }
} finally {
    [CaffeinateWin.Power]::Release()
}
exit $code
