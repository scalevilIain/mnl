Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Services' |
    Where-Object { $_.Name -notmatch 'Xbl|Xbox' } |
    ForEach-Object {
        $path = $_.PsPath
        $props = Get-ItemProperty -Path $path -ErrorAction SilentlyContinue
        if ($props.Start -ne $null) {
            Set-ItemProperty -Path $path -Name 'SvcHostSplitDisable' -Type DWord -Value 1 -Force
        }
    }
