# ============================================================
# RemoveAppx.ps1 — Removes AppX packages passed as arguments
# Requires: Windows PowerShell 5.1 (powershell.exe), NOT pwsh
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File "RemoveAppx.ps1" Microsoft.Wallet Microsoft.BingNews "*Spotify*"
#
# Or from CMD:
#   powershell -NoProfile -ExecutionPolicy Bypass -File "RemoveAppx.ps1" Microsoft.Wallet "*CandyCrush*" > nul 2>&1
# ============================================================

param(
    [switch]$NonInteractive,
    [Parameter(ValueFromRemainingArguments)]
    [string[]]$Packages
)

if ($PSVersionTable.PSVersion.Major -ge 7) {
    Write-Host 'ERROR: Use Windows PowerShell 5.1 (powershell.exe), not pwsh.' -ForegroundColor Red
    exit 1
}

if (-not $Packages -or $Packages.Count -eq 0) {
    Write-Host 'ERROR: No packages specified.' -ForegroundColor Red
    Write-Host 'Usage: powershell -File "RemoveAppx.ps1" Microsoft.Wallet "*CandyCrush*"' -ForegroundColor Yellow
    exit 1
}

# ---- Auto-elevate if not running as Administrator ----
If (!([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]'Administrator')) {
    $quotedPackages = ($Packages | ForEach-Object { "`"$_`"" }) -join ' '
    $scriptPath = $MyInvocation.MyCommand.Path
    $extraArgs = if ($NonInteractive) { '-NonInteractive ' } else { '' }
    Start-Process PowerShell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -NoExit -File `"$scriptPath`" $extraArgs$quotedPackages" -Verb RunAs
    Exit
}

# ============================================================
# ENGINE
# ============================================================

$tempDir = [System.IO.Path]::GetTempPath()
$removalScript = "$($tempDir)AppxBypassRemoval.ps1"

# ---- Run-Trusted: executes a command as TrustedInstaller ----
function Run-Trusted([string]$command) {

    # Fallback: RunAsTI snippet by AveYo, refined by RapidOS / zoicware
    function RunAsTI {
        param([Parameter(Position = 0)]$cmd, [Parameter(ValueFromRemainingArguments)]$xargs)
        $Ex = $xargs -contains '-Exit'
        $xargs = $xargs | Where-Object { $_ -ne '-Exit' }
        $wi = [Security.Principal.WindowsIdentity]::GetCurrent()
        $id = 'RunAsTI'
        $key = "Registry::HKU\$($wi.User.Value)\Volatile Environment"
        $arg = ''
        $rs = $false
        $csf = Get-PSCallStack | Where-Object { $_.ScriptName -and $_.ScriptName -like '*.ps1' } | Select-Object -Last 1
        $cs = if ($csf) { $csf.ScriptName } else { $null }
        if (!$cmd) {
            if ((whoami /groups) -like '*S-1-16-16384*') { return }
            $rs = $true
            $arr = [Environment]::GetCommandLineArgs()
            $i = [array]::IndexOf($arr, '-File')
            if ($i -lt 0) { $i = [array]::IndexOf($arr, '-f') }
            if ($i -ge 0 -and ($i + 1) -lt $arr.Count) {
                if (!$cs) { $cs = $arr[$i + 1] }
                if (($i + 2) -lt $arr.Count) {
                    $arg = ($arr[($i + 2)..($arr.Count - 1)] | ForEach-Object { "`"$($_-replace'"','""')`"" }) -join ' '
                }
            }
            else {
                $cp = if ($csf) { $csf.InvocationInfo.BoundParameters } else { Get-Variable PSBoundParameters -sc 1 -va -ea 0 }
                $ca = if ($csf) { $csf.InvocationInfo.UnboundArguments } else { Get-Variable args -sc 1 -va -ea 0 }
                if ($null -eq $cp) { $cp = @{} }
                if ($null -eq $ca) { $ca = @() }
                $arg = (@($cp.GetEnumerator() | ForEach-Object {
                            if (($_.Value -is [switch] -and $_.Value.IsPresent) -or ($_.Value -eq $true)) { "-$($_.Key)" }
                            elseif ($_.Value -isnot [switch] -and $_.Value -ne $true -and $_.Value -ne $false) { "-$($_.Key) `"$($_.Value-replace'"','""')`"" }
                        }) + @($ca | ForEach-Object { "`"$($_-replace'"','""')`"" })) -join ' '
            }
            if ($cs) { $cmd = 'powershell'; $arg = "-nop -ep bypass -f `"$cs`" $arg" }
            else { $cmd = 'powershell'; $arg = '-nop -ep bypass' }
        }
        elseif ($xargs) { $arg = $xargs -join ' ' }

        $V = ''
        'cmd', 'arg', 'id', 'key' | ForEach-Object { $V += "`n`$$_='$($(Get-Variable $_ -val)-replace"'","''")';" }
        Set-ItemProperty $key $id $($V, @'
 $I=[int32];$M=$I.module.gettype("System.Runtime.Interop`Services.Mar`shal");$P=$I.module.gettype("System.Int`Ptr");$S=[string]
 $D=@();$T=@();$DM=[AppDomain]::CurrentDomain."DefineDynami`cAssembly"(1,1)."DefineDynami`cModule"(1);$Z=[uintptr]::size
 0..5|%{$D+=$DM."Defin`eType"("AveYo_$_",1179913,[ValueType])};$D+=[uintptr];4..6|%{$D+=$D[$_]."MakeByR`efType"()}
 $F='kernel','advapi','advapi',($S,$S,$I,$I,$I,$I,$I,$S,$D[7],$D[8]),([uintptr],$S,$I,$I,$D[9]),([uintptr],$S,$I,$I,[byte[]],$I)
 0..2|%{$9=$D[0]."DefinePInvok`eMethod"(('CreateProcess','RegOpenKeyEx','RegSetValueEx')[$_],$F[$_]+'32',8214,1,$S,$F[$_+3],1,4)}
 $DF=($P,$I,$P),($I,$I,$I,$I,$P,$D[1]),($I,$S,$S,$S,$I,$I,$I,$I,$I,$I,$I,$I,[int16],[int16],$P,$P,$P,$P),($D[3],$P),($P,$P,$I,$I)
 1..5|%{$k=$_;$n=1;$DF[$_-1]|%{$9=$D[$k]."Defin`eField"('f'+$n++,$_,6)}};0..5|%{$T+=$D[$_]."Creat`eType"()}
 0..5|%{nv "A$_" ([Activator]::CreateInstance($T[$_])) -fo};function F($1,$2){$T[0]."G`etMethod"($1).invoke(0,$2)}
 $TI=(whoami /groups)-like'*S-1-16-16384*';$As=0
 if(!$TI){'TrustedInstaller','lsass','winlogon'|%{if(!$As){$9=sc.exe start $_;$As=@(gps -name $_ -ea 0|%{$_})[0]}}
 function M($1,$2,$3){$M."G`etMethod"($1,[type[]]$2).invoke(0,$3)};$H=@();$Z,(4*$Z+16)|%{$H+=M "AllocHG`lobal" $I $_}
 M "WriteInt`Ptr" ($P,$P) ($H[0],$As.Handle);$A1.f1=131072;$A1.f2=$Z;$A1.f3=$H[0];$A2.f1=1;$A2.f2=1;$A2.f3=1;$A2.f4=1
 $A2.f6=$A1;$A3.f1=10*$Z+32;$A4.f1=$A3;$A4.f2=$H[1];M "StructureTo`Ptr" ($D[2],$P,[boolean]) (($A2-as$D[2]),$A4.f2,$false)
 $Run=@($null,"powershell -win hidden -nop -c iex `$env:R; # $id",0,0,0,0x0E080600,0,$null,($A4-as$T[4]),($A5-as$T[5]))
 F 'CreateProcess' $Run;return};$env:R='';rp $key $id -force;$priv=[diagnostics.process]."GetM`ember"('SetPrivilege',42)[0]
 'SeSecurityPrivilege','SeTakeOwnershipPrivilege','SeBackupPrivilege','SeRestorePrivilege'|%{$priv.Invoke($null,@("$_",2))}
 $HKU=[uintptr][uint32]2147483651;$NT='S-1-5-18';$reg=($HKU,$NT,8,2,($HKU-as$D[9]));F 'RegOpenKeyEx' $reg;$LNK=$reg[4]
 function L($1,$2,$3){sp 'HKLM\Software\Classes\AppID\{CDCBCFCA-3CDC-436f-A4E2-0E02075250C2}' 'RunAs' $3
  $b=[Text.Encoding]::Unicode.GetBytes("\Registry\User\$1");F 'RegSetValueEx' @($2,'SymbolicLinkValue',0,6,[byte[]]$b,$b.Length)}
 L ($key-split'\\')[1] $LNK '';$R=[diagnostics.process]::start($cmd,$arg);if($R){$R.WaitForExit()};L '.Default' $LNK 'Interactive User'
'@) -type 7

        $a = "-win hidden -nop -c `n$V `$env:R=(gi `$key -ea 0).getvalue(`$id)-join''; iex `$env:R"
        $wshell = New-Object -ComObject WScript.Shell
        $wshell.Run("PowerShell.exe $a", 0, $true) >$null
    }

    $bytes = [System.Text.Encoding]::Unicode.GetBytes($command)
    $base64 = [Convert]::ToBase64String($bytes)

    try { Stop-Service -Name TrustedInstaller -Force -ErrorAction Stop -WarningAction Stop }
    catch { taskkill /im trustedinstaller.exe /f >$null }

    if ($LASTEXITCODE -eq 128 -or $LASTEXITCODE -eq 1) {
        Write-Host '[ * ] TrustedInstaller stop failed, using RunAsTI fallback...' -ForegroundColor Yellow
        RunAsTI 'PowerShell.exe' "-win hidden -encodedcommand $base64"
        Start-Sleep 1
        return
    }

    $service = Get-CimInstance -ClassName Win32_Service -Filter "Name='TrustedInstaller'"
    $defaultBin = $service.PathName
    if ($defaultBin -ne "$env:SystemRoot\servicing\TrustedInstaller.exe") {
        $defaultBin = "$env:SystemRoot\servicing\TrustedInstaller.exe"
    }

    sc.exe config TrustedInstaller binPath= "cmd.exe /c PowerShell.exe -encodedcommand $base64" | Out-Null
    sc.exe start TrustedInstaller | Out-Null
    sc.exe config TrustedInstaller binpath= "`"$defaultBin`"" | Out-Null

    try { Stop-Service -Name TrustedInstaller -Force -ErrorAction Stop -WarningAction Stop }
    catch { taskkill /im trustedinstaller.exe /f >$null }
}

# ---- Set execution policy ----
try { Set-ExecutionPolicy Unrestricted -Force -ErrorAction Stop }
catch {
    Reg.exe add 'HKLM\SOFTWARE\Policies\Microsoft\Windows\PowerShell' /v 'EnableScripts' /t REG_DWORD /d '1' /f >$null
    Reg.exe add 'HKLM\SOFTWARE\Policies\Microsoft\Windows\PowerShell' /v 'ExecutionPolicy' /t REG_SZ /d 'Unrestricted' /f >$null
}

# ---- Embed the package list into the temp removal script ----
# Wildcards and spaces break matching when passed through TrustedInstaller's
# base64 pipeline, so we write them directly into the temp file instead.
$packageListCode = ($Packages | ForEach-Object { "    '$($_ -replace "'", "''")'" }) -join "`n"

$removalCode = @"
`$aipackages = @(
$packageListCode
)

`$store = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Appx\AppxAllUserStore'
`$provisioned  = Get-AppxProvisionedPackage -Online
`$appxpackage  = Get-AppxPackage -AllUsers
`$users = @('S-1-5-18')
if (Test-Path `$store) {
    `$users += (Get-ChildItem `$store -ErrorAction SilentlyContinue | Where-Object { `$_ -like '*S-1-5-21*' }).PSChildName
}

foreach (`$choice in `$aipackages) {

    foreach (`$appx in (`$provisioned | Where-Object { `$_.PackageName -like "*`$choice*" })) {
        `$pkgName       = `$appx.PackageName
        `$pkgFamilyName = (`$appxpackage | Where-Object { `$_.Name -eq `$appx.DisplayName }).PackageFamilyName
        if (-not `$pkgFamilyName) {
            `$pkgFamilyName = (`$appxpackage | Where-Object { `$pkgName -like "*`$(`$_.Name)*" } | Select-Object -First 1).PackageFamilyName
        }
        if (`$pkgFamilyName) {
            New-Item "`$store\Deprovisioned\`$pkgFamilyName" -Force -ErrorAction SilentlyContinue | Out-Null
            Set-NonRemovableAppsPolicy -Online -PackageFamilyName `$pkgFamilyName -NonRemovable 0 -ErrorAction SilentlyContinue
        }
        Remove-AppxProvisionedPackage -PackageName `$pkgName -Online -AllUsers -ErrorAction SilentlyContinue | Out-Null
    }

    foreach (`$appx in (`$appxpackage | Where-Object { `$_.PackageFullName -like "*`$choice*" })) {
        `$pkgFull       = `$appx.PackageFullName
        `$pkgFamilyName = `$appx.PackageFamilyName

        New-Item "`$store\Deprovisioned\`$pkgFamilyName" -Force -ErrorAction SilentlyContinue | Out-Null
        Set-NonRemovableAppsPolicy -Online -PackageFamilyName `$pkgFamilyName -NonRemovable 0 -ErrorAction SilentlyContinue
        Remove-Item "`$store\InboxApplications\`$pkgFull" -Force -ErrorAction SilentlyContinue

        foreach (`$user in `$appx.PackageUserInformation) {
            `$sid = `$user.UserSecurityID.SID
            New-Item "`$store\EndOfLife\`$sid\`$pkgFull" -Force -ErrorAction SilentlyContinue | Out-Null
            Remove-AppxPackage -Package `$pkgFull -User `$sid -ErrorAction SilentlyContinue
        }

        if (-not `$appx.PackageUserInformation -or `$appx.PackageUserInformation.Count -eq 0) {
            foreach (`$sid in `$users) {
                New-Item "`$store\EndOfLife\`$sid\`$pkgFull" -Force -ErrorAction SilentlyContinue | Out-Null
                Remove-AppxPackage -Package `$pkgFull -User `$sid -ErrorAction SilentlyContinue
            }
        }

        Remove-AppxPackage -Package `$pkgFull -AllUsers -ErrorAction SilentlyContinue

        foreach (`$sid in `$users) {
            New-Item "`$store\EndOfLife\`$sid\`$pkgFull" -Force -ErrorAction SilentlyContinue | Out-Null
        }
    }
}
"@

Set-Content -Path $removalScript -Value $removalCode -Force

$command = "& `"$removalScript`""
Write-Host "[ + ] Removing $($Packages.Count) package(s) under TrustedInstaller..." -ForegroundColor Cyan
$Packages | ForEach-Object { Write-Host "      $_" -ForegroundColor DarkCyan }
Run-Trusted -command $command

# ---- Retry loop (up to 5 times) ----
$attempts = 0
do {
    Start-Sleep 2
    $remaining = Get-AppxPackage -AllUsers | Where-Object {
        $name = $_.Name; $full = $_.PackageFullName
        $Packages | Where-Object { $name -like $_ -or $full -like "*$_*" }
    }
    if ($remaining) {
        $attempts++
        Write-Host "[ * ] Still found $($remaining.Count) package(s), retry $attempts/5..." -ForegroundColor Yellow
        Run-Trusted -command $command
    }
} while ($remaining -and $attempts -lt 5)

Remove-Item $removalScript -Force -ErrorAction SilentlyContinue

# ---- Report ----
$stillThere = Get-AppxPackage -AllUsers | Where-Object {
    $name = $_.Name; $full = $_.PackageFullName
    $Packages | Where-Object { $name -like $_ -or $full -like "*$_*" }
}

if ($stillThere) {
    Write-Host "[ ! ] Could not remove $($stillThere.Count) package(s):" -ForegroundColor Red
    $stillThere | ForEach-Object { Write-Host "      $($_.PackageFullName)" -ForegroundColor Red }
} else {
    Write-Host '[ + ] All packages removed successfully.' -ForegroundColor Green
}

if (-not $NonInteractive) {
    Write-Host "`nDone. Press any key to exit..." -ForegroundColor Green
    $Host.UI.RawUI.ReadKey() >$null
}
