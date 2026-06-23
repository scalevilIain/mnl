$script = Get-Content "sendto.ps1" -Raw
$bytes = [System.Text.Encoding]::UTF8.GetBytes($script)
[Convert]::ToBase64String($bytes) | Out-File "blob.txt"
