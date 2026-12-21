function should_ignore_interface{  #is used by parse_interfaces to see if that interface is a physical interface or logical interface
    param(
            [string]$interface_name
        )
    $exceptions = ("Vlan", "vlan", "VLAN", "Loopback", "Port-channel", "GigabitEthernet0/0")
    foreach ($exception in $exceptions){
        if ($interface_name -match $exception){return $true}
    }
    return $false
}

function parse_interfaces{ #parses the interfaces in the configuration into individual objects with the attached configuration for that interface
    param(
        [array]$config
    )
    $interfaces = [ordered]@{}   #the array/dictionary of interfaces with the attached configuration
    $working_interface = $null
    foreach ($line in $config){
        if ($line -match "^interface"){
            $working_interface = ($line -split " ")[1]
            if (should_ignore_interface -interface_name $working_interface){
                #write-host ("interface $working_interface ignored")
                $working_interface = @()
                continue
            }
            $interfaces[$working_interface] = @()}
        elseif ($working_interface) {
            if ($line.trim() -eq "!"){$working_interface = $null}
            else{$interfaces[$working_interface] += $line.trim()}
        }
    }
    return $interfaces
}

function parse_vlans {
    param(
        [array]$config
    )

    $vlan_ids = @()

    foreach ($line in $config) {
        # .Trim() removes leading whitespace
        # Regex ^vlan\s+(\d+)$ looks for 'vlan' at the start, followed by space and numbers
        if ($line.Trim() -match "^vlan\s+(\d+)$") {
            $vlan_ids += $Matches[1]
        }
    }

    # Returns the list joined by a comma and space (e.g., "1, 4, 12...")
    return $vlan_ids
}

function Expand-VlanRange {
    param(
        [array]$ranges,  #takes a range or ranges from the vars file to make a list of all possible user, voice, and printer vlans
        [array]$exceptions
        )
    $expanded = @()
    foreach ($range in $ranges) {
        if ($range -match "-") {
            $limits = $range -split "-"
            $expanded += ($limits[0]..$limits[1])
            foreach ($except in $exceptions){
                $expanded = $expanded | Where-Object ($_ -ne $except)  #keeps only the items that are not like the exception
            }
        } else {
            $expanded += [int]$range
        }
    }
    return $expanded
}

function check_dhcp_snooping {
    param(
        [array]$config,            # The sh run all output
        [PSCustomObject]$check,
        [array]$vlans
    )
    $snooping = "ip dhcp snooping"
    # 1. Convert existing vlan string back to an array of integers
    $vlan_array = parse_vlans -config $config
    $allowed_ids = Expand-VlanRange -ranges $check.ranges -exceptions $check.exceptions
    # 3. Find the intersection (VLANs that exist AND are in the target range)
    $required_vlans = $vlan_array | Where-Object { $_ -in $allowed_ids }

    # 4. Search config for '$snooping' line
    $snooping_line = $config | Where-Object { $_ -match "^$snooping" }

    if (-not $snooping_line) {
        return @{ 
            'status' = "Open" 
            'finding_details' = "$snooping is not configured for any VLANs." }
    }

    # 5. Check if each required VLAN is present in the snooping line
    $missing = @()
    foreach ($v in $required_vlans) {
        # This regex checks for the VLAN ID as a whole number, or within a range (e.g., 1-10)
        # Note: Cisco range parsing is complex; this is a simplified check for the specific ID
        if ($snooping_line -notmatch "\b$v\b") {
            $missing += $v
        }
    }

    if ($missing.Count -gt 0) {
        return @{
            'status' = "Open"
            'finding_details' = "$snooping is missing for the following required VLANs: $($missing -join ', ')"
        }
    }

    return @{
        'status' = "NotAFinding"
        'finding_details' = "$snooping is correctly configured for all active target VLANs ($($required_vlans -join ', '))"
    }
}


function check_interfaces{
    param(
        [hashtable]$interfaces,
        [PSCustomObject]$check,
        [string]$v_id
    )
    $missing = $null
        if (-not $check.'negated'){
            foreach ($interface_name in $interfaces.keys){  #iterates over all interface names
                $present = $interfaces[$interface_name] | Where-Object {$_ -like "*$($check.'value')*"}     #checks for configuration lines in configuration for one interface
                foreach ($exception in $($check.'exceptions')){     #iterates through all expemtions in .json
                    if($interfaces[$interface_name] | Where-Object{$_ -like "*$exception*"}){   #looks for expemtion in interface configuration
                        $exempt = $true
                    }
                }
                if ((-not $present)-and (-not $exempt)){
                    if ($missing){$missing = "$missing, $interface_name"}
                    else{$missing = $interface_name}
                }
            }
            
            if ($missing.count -gt 0){
                $results = @{
                    'status' = "Open"
                    'finding_details' = $missing
                    'V_ID' = $v_id
                }
            }
            else{
                $results = @{
                    'status' = "NotAFinding"
                    'finding_details' = $missing
                    'V_ID' = $v_id
                }
            }
        }
        elseif ($check.'negated') {
            $contains = $null
            foreach ($interface_name in $interfaces.keys){
                $present = $interfaces[$interface_name] | Where-Object {$_ -like "*$required*"}
                foreach ($exception in $exceptions){
                    if($interfaces[$interface_name] | Where-Object{$_ -like "*$exception*"}){
                        $exempt = $true`
                    }
                }
                if (($present)-and (-not $exempt)){
                    if ($contains){
                    $contains = $contains, $interface_name}
                    else{$contains = $interface_name}
                }
            }

            if ($contains.count -gt 0){
                $results = @{
                    'status' = "Open"
                    'finding_details' = $contains
                    'V_ID' = $v_id
                    }
            }
            else{
                $results = @{
                    'status' = "NotAFinding"
                    'finding_details' = $contains
                    'V_ID' = $v_id
                }
            }

    }
    return $results

}

function parse_users{ #parses the SNMP users into objects with the attached configuration for that user
    param(
        [array]$config
    )
    $users = @{}
    $working_user = $null
    foreach ($line in $config){
        if ($line -match "User name: *"){
            $working_user = ($line -split " ")[-1]
            $users[$working_user] = @()}
        elseif ($working_user){
            $users[$working_user] += $line.trim()
        }
    }
    return $users
}

function check_config_block {
    param (
        [string]$config_block,
        [PSCustomObject]$check
    )

    $all_blocks_found = $true
    $details = @()

    # Iterate through each required configuration block defined in the JSON
    foreach ($resolvedBlock in $check.resolvedBlocks) {
        $required_config = $resolvedBlock.config
        
        # Check if the multi-line configuration block exists within the full device configuration
        if ($config_block -notlike "*$required_config*") {
            $all_blocks_found = $false
            $details += "Missing required configuration block starting with: $($resolvedBlock.key)"
        } else {
            $details += "Configuration block starting with '$($resolvedBlock.key)' was found."
        }
    }

    if ($all_blocks_found) {
        return @{
            status = "NotAFinding"
            finding_details = "All required configuration blocks were found."
        }
    } else {
        return @{
            status = "Open"
            finding_details = $details -join "`n"
        }
    }
}


function combin_logic{
    param(
        [hashtable]$interstate
    )

    $result = "NotAFinding"
    $comment = ""
    foreach($key in $interstate.Keys){
        if ($interstate[$key]['status'] -eq "Open"){$result = "Open"}
        $comment = "$comment
$($interstate[$key]['finding_details'])"
    }
    $results = [PSCustomObject]@{
        'status' = $result
        'finding_details' = "$comment"
    }
    return $results

}


function set_stig{
    param(
        [array]$results
    )

    $temp2 = $false
    $temp2 = $l2s.stigs.rules | Where-Object ($_.group_id -like $result.id)
    if ($temp2){
        $_.status = $result.status
        $_.finding_details = $result.finding_details
    } 
    $temp2 = $ndm.stigs.rules | Where-Object ($_.group_id -like $result.id)
    if($temp2){
        $_.status = $result.status
        $_.finding_details = $result.finding_details
    } 
}
