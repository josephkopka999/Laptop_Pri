#region random generator
$random = @()
for ($x = 0; $x -lt 900; $x++) {
    $random += [string]$x
}
#endregion

function is_present {
    param([array]$random) # Accept $random as a parameter instead of $using:

    $new_random = Get-Random -Minimum 1 -Maximum 10000
    $out = @{}
    $out["random"] = $new_random

    if ($random -contains [string]$new_random) {
        $out["present"] = $true
    } else {
        $out["present"] = $false
    }
    return $out
}

function jobs {
    param(
        [int]$threadlimit = 8,
        [scriptblock]$scriptblock,
        [array]$random
    )

    $job_names = @()
    for ($x = 0; $x -lt $threadlimit; $x++) {
        $job_names += "job$x"
    }

    foreach ($name in $job_names) {
        # $null = prevents Start-Job from polluting the return array
        # @(,$random) wraps the array so PowerShell passes it intact as 1 argument
        $null = Start-Job -Name $name -ScriptBlock $scriptblock -ArgumentList @(,$random)
    }

    return $job_names
}

function return_jobs {
    param(
        [string[]]$job_names, # Changed from [string] to [string[]] array
        [array]$random
    )

    $out = @{}
    $out["new"] = $false
    $out["random"] = $random

    $null = Wait-Job -Name $job_names

    foreach ($name in $job_names) { # Fixed variable name from $names to $job_names
        $result = Receive-Job -Name $name
        if ($result.present -eq $false) {
            $out["new"] = $true
            # Avoid adding duplicates if 2 jobs in the same batch roll the same new number
            if ($random -notcontains [string]$result.random) {
                $random += [string]$result.random
            }
            $out["random"] = $random
        }
    }

    Remove-Job -Name $job_names
    return $out
}

# Clean up any leftover jobs before starting
Get-Job -Name "job*" -ErrorAction SilentlyContinue | Remove-Job -Force -errorAction SilentlyContinue

$names = jobs -threadlimit 100 -scriptblock ${function:is_present} -random $random

$continue = $true
while ($continue -eq $true) {
    $result = return_jobs -job_names $names -random $random

    if ($result.new -eq $true) {
        $random = $result.random
        Write-Host ("New random found, current count: $($random.Count)") -ForegroundColor Green
        $names = jobs -threadlimit 100 -scriptblock ${function:is_present} -random $random
    } else {
        Write-Host ("No new random found in this batch. Final count: $($random.Count)") -ForegroundColor Yellow
        $continue = $false
    }
}
write-host $random
