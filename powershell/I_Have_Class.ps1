
class printer {
    static [hashtable]$registry_id = @{}
    static [hashtable]$registry_hostname = @{}
    static [int]$total = 0

    [string]$hostname
    [string]$ipaddress
    [string]$manufacturer
    [string]$model
    [string]$firmware
    [bool]$online = $false
    [int]$snmp_version = 3
    [bool]$https = $true
    [int]$id

    printer([string]$hostname){
        $this.id = [printer]::total
        [printer]::total++
        [printer]::registry_id[$this.id] = $this

        if ($hostname -ne $null -and $hostname -ne "") {
            $this.hostname = $hostname
            [printer]::registry_hostname[$hostname] = $this
            [printer]::registry_hostname[$hostname]['id'] = $this.id
        }

        
    }

}

$printer1 = [printer]::new("hp")
$printer2 = [printer]::new("dell")
$printer3 = [printer]::new("lexmark")



#$printer1

$x = 0
foreach ($printer in [printer]::registry_hostname.Keys) {
    $printer
    [printer]::registry_hostname.$printer.ipaddress = "192.168.1.$x"
    [printer]::registry_hostname.$printer.manufacturer = "Manufacturer$x"
    [printer]::registry_hostname.$printer.model = "Model$x"
    [printer]::registry_hostname.$printer.firmware = "Firmware$x"
    [printer]::registry_hostname.$printer.online = $true
    $x++
}

[printer]::registry_hostname
[printer]::registry_hostname.Values

[printer]::registry_id
[printer]::registry_id.Values

$printer2.online = $false

#Write-Output $printers.Values

#write-host $printers.where({$_.online -eq $true})

#foreach ($printer in $printers){
#    $printer.Values
#}