Set-Location $PSScriptRoot

# Import shared helper functions
#get-children -path "$PSScriptRoot\functions\*" -recurse | foreach {.$_.fullname}
Get-ChildItem -Path "$PSScriptRoot\functions" -Recurse -Filter '*.ps1' |
    ForEach-Object {
        . $_.FullName
    }

#region import json
$basline_conf = Get-Content -Raw .\JSONs\vars_v2.json | ConvertFrom-Json
$l2s = Get-Content -Raw .\JSONs\Cisco_IOS_XE_Switch_L2S_STIG-V3R2.json | ConvertFrom-Json
$ndm = Get-Content -Raw .\JSONs\Cisco_IOS_XE_Switch_NDM_STIG-V3R5.json | ConvertFrom-Json
#endregion
Write-Host "
---------------------------------------------------------

    _   _   _ _____ ___    ____ _____ ___ ____ 
   / \ | | | |_   _/ _ \  / ___|_   _|_ _/ ___|
  / _ \| | | | | || | | | \___ \ | |  | | |  _ 
 / ___ \ |_| | | || |_| |  ___) || |  | | |_| |
/_/   \_\___/  |_| \___/  |____/ |_| |___\____|
                                                                                                                                                           
Scripted by: Joseph Kopka
Date: 06-16-2026
Ver: .2

NOTE - Please report any bugs to joseph.kopka@us.af.mil


---------------------------------------------------------
`n" -ForegroundColor Yellow



$device_ip = read-host ("Device IP")
$username = Read-Host ("Username")
$config = @()
$config = ssh_connection -username $username -device_ip $device_ip



$vlans = parse_vlans -config $config
$interfaces = parse_interfaces -config $config

$results = switch_statement -config $config -interfaces $interfaces -basline_conf $basline_conf -vlans $vlans
write-host ($results | ConvertTo-Json -Depth 5)
#$results
