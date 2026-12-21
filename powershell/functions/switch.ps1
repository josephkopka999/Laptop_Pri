
function switch_statement{
    param(
        [array]$config,
        [hashtable]$interfaces,
        [PSCustomObject]$basline_conf,
        [array]$vlans
    )
    $data = @{}
    $config_block
    foreach($line in $config){
        $config_block = """$config_block
$line"""
    }
    
    foreach ($stig in $basline_conf.stigchecks){ #iterates through every V_ID in config_vars
        $interstate = @{}
        $v_id = $stig.id
        $x = 0
        foreach($check in $stig.checks){ #one "step" will occur for each requirment in the config_vars
            $interstate[$x] = @{}
            switch ($check.type) {
                0 { #switch stament checks for specific configuration lines in each interface
                        $temp = @{}
                        $temp = check_interfaces -interfaces $interfaces -check $check -v_id $v_id #-v_id $v_id -required $requirment
                        if ($temp.'status' -eq "Open"){
                            $missing = $($temp.'finding_details')
                            $interstate[$x] = @{
                                'status' = "Open"
                                'finding_details' = ("""The following interfaces are missing $($check.'value'):  
$missing""")
                            }
                        }
                        elseif ($temp[0] -eq "NotAFinding") {
                            $interstate[$x] = @{
                                'status' = "NotAFinding"
                                'finding_details' = "All interfaces are configured with $check.value"
                            }
                        }
                }

                1 { #checks the number of occurances of a line beggining with a specific word in the configuration
                        $count = 0
                        $requirement = $check.'value'
                        foreach ($line in $config){
                            if ($line -match $requirement){
                                $count = $count + 1
                            }
                        }
                        $occurances = $check.'occurrences'
                        if ($count -eq $occurances){
                            $interstate[$x] = @{
                                'status' = "NotAFinding"
                                'finding_details' = "$requirement occurs $occurances times as expected"
                            }
                            #['status'] = "NotAFinding"
                            #$interstate[$x]['finding_details'] = "$requirement occurs $check.occurances] times as expected"
                        }
                        else{
                            $interstate[$x] = @{
                                'status' = "Open"
                                'finding_details' = "$requirement occurs $count times this is outside of normal"
                            }
                            #['status'] = "Open"
                            #$interstate[$x]['finding_details'] = "$requirement occurs $check.occurances times this is outside of normal"
                        }
                    
                }
                2 { #if an interface has this it must have this
                    $first_required = check_interfaces -interfaces $interfaces -check $check -v_id $v_id
                    $second_required = check_interfaces -interfaces $interfaces -check $check -v_id $v_id
                    $missing = @()
                    if ($first_required[1]){
                        foreach($interface in $first_required[1]){
                            if(-not (Where-Object{$interface -like $second_required})){
                                $missing += $interface
                            }
                        }
                    }
                    if($missing.length -gt 0){
                        $interstate[$x] = @{
                            'status' = "Open"
                            'finding_details' = "interfaces containing '$check.if' are not configured with '$check.then'"
                        }
                        #['status'] = "Open"
                        #$interstate[$x]['finding_details'] = "interfaces containing '$check.if' are not configured with '$check.then'"
                    }
                    elseif($missing.length -eq 0){
                        $interstate[$x] = @{
                            'status' = "NotAFinding"
                            'finding_details' = "all interfaces containing '$check.if' are also configured with '$check.then'"
                        }
                        #['status'] = "NotAFinding"
                        #$interstate[$x]['finding_details'] = "all interfaces containing '$check.if' are also configured with '$check.then'"
                    }
                }
                3 {
                    $interstate[$x] = check_dhcp_snooping -check $check -config $config -vlans $vlans
                }
                4{ #needs to be able to check the running config for a block of configuration/ blcks
                    $interstate[$x] = check_config_block -config_block $config_block -check $check  #AI slop need to check
                    Write-Host "$v_id is AI slop need to check"
                }
            }
            $x += 1
        
        $data[$v_id] = @{}
        $data.$v_id = combin_logic -interstate $interstate
        }
    }
    return $data
}