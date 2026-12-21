function wildcard{
    param(
        [string]$subnet_mask
    )
    $mask_octets = $subnet_mask.Split('.')
    $wildcard_octets = @{
        0 = [int](255 - [int]$mask_octets[0])
        1 = [int](255 - [int]$mask_octets[1])
        2 = [int](255 - [int]$mask_octets[2])
        3 = [int](255 - [int]$mask_octets[3])
    }
    return $wildcard_octets
}
function octets{
    param(
        [string]$address
    )
    $octets = @()
    $octets = $address.Split('.')

    $octets_binary = @{
        0 = [convert]::ToString([Convert]::ToString([int]$octets[0], 2)).PadLeft(8, '0')
        1 = [convert]::ToString([Convert]::ToString([int]$octets[1], 2)).PadLeft(8, '0')
        2 = [convert]::ToString([Convert]::ToString([int]$octets[2], 2)).PadLeft(8, '0')
        3 = [convert]::ToString([Convert]::ToString([int]$octets[3], 2)).PadLeft(8, '0')
    }
    return $octets_binary
}
function todecimal{
    param(
        [pscustomobject]$binary
    )
    $decimal = @{}
    foreach ($key in $binary.Keys) {
        $decimal[$key] = [Convert]::ToInt32($binary[$key], 2)
        write-host $decimal[$key]
    }
    $address = "$($decimal[0]).$($decimal[1]).$($decimal[2]).$($decimal[3])"
    return $address
}

function subnetting{
    param(
        [string]$ip_address,
        [string]$subnet_mask
    )
    $ip_octets = @{}
    $mask_octets = @{}
    $ip_octets = octets -address $ip_address
    $mask_octets = octets -address $subnet_mask
    $corrected_octet = @{}
    foreach ($key in $ip_octets.Keys) {
        for ($x = 0; $x -lt 8; $x++) {
            if(($mask_octets[$key][$x] -eq '0') -and ($ip_octets[$key][$x] -eq '1')) {
                $bad = $true
                if ($corrected_octet[$key]){
                $corrected_octet[$key] = $corrected_octet[$key] + 0}
                else{
                    $corrected_octet[$key] = 0
                }
            }
            else {
                if ($corrected_octet[$key]){
                $corrected_octet[$key] = $corrected_octet[$key] + $ip_octets[$key][$x]}
                else{
                    $corrected_octet[$key] = $ip_octets[$key][$x]
                }
            } 
        }
    }
    if($bad){
        $good_ip = todecimal -binary $corrected_octet
        write-host "provided ip address is not the network ID"
        $want = read-host "use the corrected ip? $($good_ip) (y/n)"
        if($want -eq 'y'){
            $ip_address = $good_ip
        } 
        else {
            write-host "exiting script"
            return $false
        }
    }
    $ip_octets = $ip_address.Split('.')
    foreach ($key in $ip_octets.Keys) {
        $ip_octets[$key] = [int]$ip_octets[$key]
    }
    $wildcard_octets = wildcard -subnet_mask $subnet_mask
    $original_ip = $ip_octets.Clone()
    write-host $wildcard_octets
    while ([int]$ip_octets[0] -le [int]($([int]$original_ip[0]) + $([int]$wildcard_octets[0]))){
        while ([int]$ip_octets[1] -le [int]($([int]$original_ip[1]) + $([int]$wildcard_octets[1]))){
            while ([int]$ip_octets[2] -le [int]($([int]$original_ip[2]) + $([int]$wildcard_octets[2]))){
                while ([int]$ip_octets[3] -le [int]($([int]$original_ip[3]) + $([int]$wildcard_octets[3]))){
                    write-host "$($ip_octets[0]).$($ip_octets[1]).$($ip_octets[2]).$($ip_octets[3])"
                    $ip_octets[3] = [int]$ip_octets[3] + 1
                }
                $ip_octets[3] = [int]$original_ip[3]
                $ip_octets[2] = [int]$ip_octets[2] + 1
            }
            $ip_octets[2] = [int]$original_ip[2]
            $ip_octets[1] = [int]$ip_octets[1] + 1
        }
        $ip_octets[1] = [int]$original_ip[1]
        $ip_octets[0] = [int]$ip_octets[0] + 1
    }
}
$ip = "5.16.7.11"
$snm = "255.255.254.0"
$results = subnetting -ip_address $ip -subnet_mask $snm
write-host $results