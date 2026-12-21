function ssh_connection{
    param(
        [string]$device_ip,
        [string]$username
    )

    $commands = @"
    terminal length 0
    sh run all
    sh vlan brief  
    sh snmp u
"@  #sh snmp u must be the last command

    $running_conf = $commands | SSH -T  $username@$device_ip
    return $running_conf 

}