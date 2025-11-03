# Example:
# C:\Windows\SysWOW64\WindowsPowerShell\v1.0\powershell.exe -ExecutionPolicy ByPass C:\local\TS_Remove_from_Collection.ps1 %msgsc %msgsys
# %msgsc = Site-Code
# %msgsys = ComputerName

# Set required Input Parameters

Param(
	[string]$strSiteCode,
	[string]$strComputerName
)

$erroractionpreference = "SilentlyContinue"

Start-Transcript -path "c:\Skripte\SCCM\OSDRemoveFromCollectionAfterSuccess\Log\$strComputerName.log"

# Set variables
$CollectionIDs = "<first>;<second>;<third>;<fourth>"
$bEventlogEntry = "1"
$bClearPXE = "0"

If($strSiteCode -and $strComputerName){ }
else{
	Write-Host "SiteCode and Computername is missing."
    exit
}

# Import SCCM Module
$SCCM_Module = (get-item $env:SMS_ADMIN_UI_PATH).parent.FullName + "\ConfigurationManager.psd1"
Import-Module $SCCM_Module
CD $strSiteCode":"

# Remove Client from Collections

# Get Collection array
$aCollections = ($CollectionIDs).Split(";")

# Check for each collection if a directmembership exist, and remove it
foreach($Collection in $aCollections){
$TrytoRemove = 1

# Check if Collection exists, if not, write an event log error
If((Get-CMDeviceCollection -CollectionId $Collection).Count -eq 0){
    write-eventlog -logname Application -source "SMS Client" -eventID 3001 -entrytype Error -message "Collection $Collection does no longer exist, please remove from SCCM script TS_Remove_From_Collection!" -category 1 -rawdata 10,20
    $TrytoRemove = 0
} else {
    If((Get-CMDeviceCollectionDirectMembershipRule -CollectionId $Collection -ResourceName $strComputerName).count -eq 0) {
    # DirectMemberShipRule does not exist, no need to delete
    $TrytoRemove = 0 }
}

If($TrytoRemove -eq 1){
    #Write Eventlog entry
    If($bEventlogEntry -eq 1){
        write-eventlog -logname Application -source "SMS Client" -eventID 3001 -entrytype Information -message "Computer $strComputerName will be removed from Collection $Collection" -category 1 -rawdata 10,20
    }
    #Remove Client from collection
    Remove-CMDeviceCollectionDirectMembershipRule -CollectionId $Collection -ResourceName $strComputerName -Force
    
    #Clear PXE Flag
    If($bClearPXE -eq 1){
        Clear-CMPxeDeployment -DeviceName $strComputerName
    }
}
}

Stop-Transcript