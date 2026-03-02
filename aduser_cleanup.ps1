Import-Module ActiveDirectory

# Thresholds
$deactivateDays = 150
$deleteDays = 365

# Current date
$now = Get-Date

# Log file
$logFile = "ADCleanupLog.txt"
Add-Content -Path $logFile -Value "=== AD Cleanup started at $now ==="

# SMTP settings (adjust for your environment)
$smtpServer = "mail.yourdomain.com"
$from = "adcleanup@yourdomain.com"

function Send-Notification {
    param(
        [string]$to,
        [string]$subject,
        [string]$body
    )
    Send-MailMessage -From $from -To $to -Subject $subject -Body $body -SmtpServer $smtpServer
}

# Step 1: Deactivate users inactive for 150+ days
$inactiveUsers = Get-ADUser -Filter {Enabled -eq $true} -Properties LastLogonDate, DistinguishedName | Where-Object {
    $_.LastLogonDate -eq $null -or ($now - $_.LastLogonDate).Days -gt $deactivateDays
}

foreach ($user in $inactiveUsers) {
    Disable-ADAccount -Identity $user.SamAccountName
    $msg = "Deactivated user: $($user.SamAccountName) (LastLogon: $($user.LastLogonDate))"
    Write-Host $msg
    Add-Content -Path $logFile -Value $msg

    # Find OU manager (assuming 'managedBy' attribute is set)
    $ouManager = (Get-ADUser -Identity $user -Properties ManagedBy).ManagedBy
    if ($ouManager) {
        $managerEmail = (Get-ADUser -Identity $ouManager -Properties mail).mail
        if ($managerEmail) {
            Send-Notification -to $managerEmail -subject "AD Cleanup: User Deactivated" -body $msg
        }
    }
}

# Step 2: Delete users inactive for 365+ days
$toDeleteUsers = Get-ADUser -Filter {Enabled -eq $false} -Properties LastLogonDate, DistinguishedName | Where-Object {
    $_.LastLogonDate -eq $null -or ($now - $_.LastLogonDate).Days -gt $deleteDays
}

foreach ($user in $toDeleteUsers) {
    Remove-ADUser -Identity $user.SamAccountName -Confirm:$false
    $msg = "Deleted user: $($user.SamAccountName) (LastLogon: $($user.LastLogonDate))"
    Write-Host $msg
    Add-Content -Path $logFile -Value $msg

    # Notify OU manager
    $ouManager = (Get-ADUser -Identity $user -Properties ManagedBy).ManagedBy
    if ($ouManager) {
        $managerEmail = (Get-ADUser -Identity $ouManager -Properties mail).mail
        if ($managerEmail) {
            Send-Notification -to $managerEmail -subject "AD Cleanup: User Deleted" -body $msg
        }
    }
}

Add-Content -Path $logFile -Value "=== AD Cleanup finished at $(Get-Date) ==="
