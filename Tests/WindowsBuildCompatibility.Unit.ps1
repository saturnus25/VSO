param([string]$SourcePath=(Join-Path (Split-Path -Parent $PSScriptRoot) 'VSO7.ps1'))

$ErrorActionPreference='Stop'
$tokens=$null
$errors=$null
$ast=[Management.Automation.Language.Parser]::ParseFile($SourcePath,[ref]$tokens,[ref]$errors)
if($errors.Count){throw ($errors -join [Environment]::NewLine)}

foreach($name in @(
    'Get-VSO7ExtremeBuildAuthorizationVSO','Get-VSO7ConsoleTextVSO','Confirm-Word','Write-VSO7Log',
    'Start-VSOTrustedMemoryHostBootstrap','Invoke-ApplyExtremeSelection','New-VSO7OperationOutcomeR76VSO',
    'Get-TweakUnavailableReasonVSO','Get-VSO7ExtremeServiceDefinitions','Get-VSO7ExtremeServiceBaselineVSO',
    'Get-VSO7ExtremeRegistryDefinitions','Get-VSO7ExtremePowerDefinitions','Test-PowerSettingAvailableVSO',
    'Get-VSO7ExtremeFeatureDefinitions','Test-VSO7ExtremeFeatureStableStateVSO','Get-VSO7ExtremeFeatureStateClassVSO'
)){
    $definition=$ast.Find({param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $name},$true)
    . ([scriptblock]::Create($definition.Extent.Text))
}

function Assert-Test([bool]$Condition,[string]$Message){
    if(-not$Condition){throw $Message}
    Write-Output ('PASS '+$Message)
}

# Exercise the external -File binding and the actual trusted host with an inert payload.
$tempPath=Join-Path ([IO.Path]::GetTempPath()) ('VSO7.BuildOption.'+[guid]::NewGuid().ToString('N')+'.ps1')
$exe=Join-Path ([Environment]::SystemDirectory) 'WindowsPowerShell\v1.0\powershell.exe'
$forceParameter=$ast.ParamBlock.Parameters | Where-Object {$_.Name.VariablePath.UserPath -eq 'Force'}
try{
    [IO.File]::WriteAllText($tempPath,('[CmdletBinding()]param('+ $forceParameter.Extent.Text +')' + "`n" + 'if($Force){exit 23};exit 0'))
    & $exe -NoProfile -File $tempPath --force
    Assert-Test ($LASTEXITCODE-eq23) 'Windows PowerShell CLI binds --force.'
}finally{
    [IO.File]::Delete($tempPath)
}
function Write-VSO7EarlyStartupTimelineVSO {}
$bootstrap=@{
    PowerShellExe=$exe;OriginalSourcePath=$SourcePath;ExpectedUserSid=[Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    DirectAction='Extreme';Wait=$true
    LoadedScriptText=@'
param([switch]$VSOTrustedHost,[switch]$VSOTrustedMemoryHost,[string]$VSOOriginalSourcePath,
      [string]$VSOExpectedSourceSha256,[string]$VSOExpectedUserSid,[string]$DirectAction,
      [string]$StartupProbe,[switch]$VSOInternalHandoff,[switch]$Force)
if($Force){exit 23}
exit 0
'@
}
Assert-Test ((Start-VSOTrustedMemoryHostBootstrap @bootstrap -AllowUnvalidatedBuild)-eq23) 'The trusted memory host receives Force.'
Assert-Test ((Start-VSOTrustedMemoryHostBootstrap @bootstrap -InternalHandoff -AllowUnvalidatedBuild)-eq23) 'The internal handoff receives Force.'
Assert-Test ((Start-VSOTrustedMemoryHostBootstrap @bootstrap)-eq0) 'Normal startup leaves Force unset.'

# Simulate each preflight boundary and track calls through the real apply function.
$script:Language='en'
$script:GuiMode=$false
$script:Force=$false
$script:ValidatedBuildMax=26200
$script:AcceptedUnvalidatedBuild=$null
$script:Build=26200
$script:Calls=[Collections.Generic.List[string]]::new()
$script:Log=[Collections.Generic.List[string]]::new()
$script:Visible=[Collections.Generic.List[string]]::new()
$script:Reply=''
$script:ApproveGui=$false
$script:PendingReboot=$false
$script:RestorePointReady=$true
$script:BackupReady=$true
$script:FailWriter=$false
$script:ServiceStatus='Running'
$script:RegistryKind='DWord'
$script:BitLocker='Off'
$script:CanReadBcd=$true
$script:CanReadPower=$true
$script:DeviceGuardKey=$true
$fixtures=@{DeviceGuard=$true;Features=@{'Microsoft-Windows-Subsystem-Linux'='Enabled';VirtualMachinePlatform='Disabled'}}

function Get-WindowsBuildVSO {return $script:Build}
function Write-VSOHost {param($Object);$script:Visible.Add([string]$Object)}
function Convert-VSOText {param($Value);return $Value}
function Write-Title {}
function Pause-Vico {}
function Read-VSOHost {
    param($Prompt)
    $script:Calls.Add([string]$Prompt)
    return $script:Reply
}
function Show-VSO7GuiConfirmVSO {
    param($Message,[switch]$DefaultNo)
    if(-not$DefaultNo){throw 'Compatibility confirmation must default to No.'}
    $script:Calls.Add('GUI confirmation')
    return $script:ApproveGui
}
function Invoke-VSO7Preflight {$script:Calls.Add('Global preflight');return $true}
function Test-PendingRebootVSO {return $script:PendingReboot}
function Require-RestorePoint {$script:Calls.Add('Restore point');return $script:RestorePointReady}
function Load-State {}
function Load-ExtremeState {$script:ExtremeState=@{AppliedTweaks=@();PendingTweaks=@()}}
function New-RecoveryBundle {$script:Calls.Add('Backup');if(-not$script:BackupReady){throw 'mock backup failed'};return 'mock-bundle'}
function Finalize-RecoveryBundle {$script:Calls.Add('Finalize')}
function Get-ExtremeConflictWarnings {}
function Get-RiskNameVSO {return [string]$args[0]}
function Get-RiskColorVSO {return 'Red'}
function Get-VSO7ServiceStatusVSO {return $script:ServiceStatus}
function Get-RegistrySnapshot {
    param($Path,$Name)
    return [pscustomobject]@{Exists=($Name-ne'DelayedAutoStart');Kind=$script:RegistryKind;Value=2}
}
function Test-Path {return $script:DeviceGuardKey}
function Test-SecuritySettingLockedVSO {return $false}
function Get-BitLockerProtectionStateVSO {return $script:BitLocker}
function Get-BcdSnapshotVSO {if(-not$script:CanReadBcd){throw 'BCD read failed'}}
function Get-ActivePowerSchemeGuid {return 'mock-power-scheme'}
function Get-PowerAliasGuidVSO {return 'mock-power-guid'}
function Invoke-NativeCommandVSO {}
function Get-VSO7PowerSettingProviderSnapshotVSO {if(-not$script:CanReadPower){throw 'Power API unavailable'}}
function Get-Command {}
function Start-PendingExtremeTweakVSO {$script:Calls.Add('Journal')}
function Complete-AppliedExtremeTweakVSO {$script:Calls.Add('Commit')}
function Invoke-VSOTweak {$script:Calls.Add('Writer');if($script:FailWriter){throw 'mock writer failed'}}
function Restore-ExtremeTweak {$script:Calls.Add('Rollback');return $true}
$script:LogFile=Join-Path ([IO.Path]::GetTempPath()) ('VSO7.BuildAudit.'+[guid]::NewGuid().ToString('N')+'.log')
try{
    Write-VSO7Log 'Build audit' 'WARN' -FileOnly
    Write-VSO7Log 'Visible warning' 'WARN'
    $written=[IO.File]::ReadAllText($script:LogFile)
    Assert-Test ($written.Contains('Build audit')-and$written.Contains('Visible warning')-and-not$script:Visible.Contains('Build audit')-and$script:Visible.Contains('Visible warning')) 'FileOnly keeps the audit entry in the log while regular warnings still reach the screen.'
}finally{
    [IO.File]::Delete($script:LogFile)
}
function Write-VSO7Log {
    param($Message,$Level,[switch]$FileOnly)
    $script:Log.Add($Message)
    if(-not$FileOnly){Write-VSOHost $Message}
}

$dism=New-Module -Name Dism -ArgumentList $fixtures -ScriptBlock {
    param($Fixtures)
    function Get-WindowsOptionalFeature {
        [CmdletBinding()]param([switch]$Online,[string]$FeatureName)
        if($Fixtures.Features.ContainsKey($FeatureName)){[pscustomobject]@{State=$Fixtures.Features[$FeatureName]}}
    }
    Export-ModuleMember -Function Get-WindowsOptionalFeature
}
$cim=New-Module -Name CimCmdlets -ArgumentList $fixtures -ScriptBlock {
    param($Fixtures)
    function Get-CimInstance {
        [CmdletBinding()]param($Namespace,$ClassName)
        if($Fixtures.DeviceGuard){[pscustomobject]@{VirtualizationBasedSecurityStatus=2}}
    }
    Export-ModuleMember -Function Get-CimInstance
}
Import-Module -ModuleInfo $dism,$cim -Scope Local

Assert-Test ((Get-VSO7ExtremeBuildAuthorizationVSO -MaxRisk 4).Validated-and$script:Calls.Count-eq0) 'A validated build has no compatibility prompt.'
$script:Build=26300
Assert-Test ((Get-VSO7ExtremeBuildAuthorizationVSO -MaxRisk 2).Allowed-and$script:Calls.Count-eq0) 'A newer build does not require confirmation for low-risk tweaks.'
$denied=Get-VSO7ExtremeBuildAuthorizationVSO -MaxRisk 3
Assert-Test (-not$denied.Allowed-and$null-eq$script:AcceptedUnvalidatedBuild) 'Declining a newer build does not persist consent.'
$script:Reply='I ACCEPT UNVALIDATED BUILD'
$accepted=Get-VSO7ExtremeBuildAuthorizationVSO -MaxRisk 3
$again=Get-VSO7ExtremeBuildAuthorizationVSO -MaxRisk 4
Assert-Test ($accepted.Authorization-eq'Confirmed'-and$again.Authorization-eq'SessionConsent'-and$script:Calls.Count-eq2) 'The console asks once after accepting and reuses consent across both risk levels.'
$script:GuiMode=$true
$script:ApproveGui=$true
$script:Build=0
$unknown=Get-VSO7ExtremeBuildAuthorizationVSO -MaxRisk 4
$again=Get-VSO7ExtremeBuildAuthorizationVSO -MaxRisk 4
Assert-Test ($unknown.Allowed-and-not$unknown.Validated-and$again.Authorization-eq'SessionConsent'-and$script:Calls.Count-eq3) 'GUI can accept an unreadable build without CLI arguments and remembers consent.'

$service=[pscustomobject]@{Id='services.spooler';Name='Mock printer service';Risk=3;Restart=$false;Reversible=$true}
$script:Build=26300
$script:Calls.Clear()
$script:Log.Clear()
$outcome=Invoke-ApplyExtremeSelection -Tweaks @($service)
$second=Invoke-ApplyExtremeSelection -Tweaks @($service)
Assert-Test ($outcome.Status-eq'Success'-and$second.Status-eq'Success'-and@($script:Calls|Where-Object {$_-eq'GUI confirmation'}).Count-eq3-and$script:Log[1]-match'authorization=SessionConsent') 'Inside the GUI, the two runs share one build confirmation and each asks for operation approval.'
$script:GuiMode=$false
$script:Build=26300
$script:Force=$true
$script:Calls.Clear()
$script:Reply=''
$outcome=Invoke-ApplyExtremeSelection -Tweaks @($service)
Assert-Test ($outcome.Status-eq'Cancelled'-and($script:Calls -join ',')-eq'Global preflight,Type exactly: HIGH') 'Force skips the build prompt but still asks for the risk confirmation.'
$script:Reply='HIGH'
$script:PendingReboot=$true
$script:Calls.Clear()
$outcome=Invoke-ApplyExtremeSelection -Tweaks @($service)
Assert-Test ($outcome.Status-eq'Failed'-and($script:Calls -join ',')-eq'Global preflight') 'Force still blocks on a pending reboot.'
$script:PendingReboot=$false
$script:RestorePointReady=$false
$script:Calls.Clear()
$outcome=Invoke-ApplyExtremeSelection -Tweaks @($service)
Assert-Test ($outcome.Status-eq'Failed'-and$script:Calls.Contains('Restore point')-and-not$script:Calls.Contains('Backup')) 'Force still requires a restore point.'
$script:RestorePointReady=$true
$script:BackupReady=$false
$script:Calls.Clear()
$outcome=Invoke-ApplyExtremeSelection -Tweaks @($service)
Assert-Test ($outcome.Status-eq'Failed'-and$script:Calls.Contains('Backup')-and-not$script:Calls.Contains('Journal')-and-not$script:Calls.Contains('Writer')) 'A failed backup prevents both journaling and execution.'
$script:BackupReady=$true
$script:RegistryKind='String'
$script:Calls.Clear()
$script:Log.Clear()
$outcome=Invoke-ApplyExtremeSelection -Tweaks @($service)
Assert-Test ($outcome.Status-eq'Failed'-and$outcome.Error-match'REG_DWORD'-and-not$script:Calls.Contains('Writer')-and@($script:Log|Where-Object {$_-match'authorization=Force'}).Count-eq0) 'A service with an unreadable start configuration never reaches the writer.'
$script:RegistryKind='DWord'
$script:Calls.Clear()
$script:Log.Clear()
$outcome=Invoke-ApplyExtremeSelection -Tweaks @($service)
Assert-Test ($outcome.Status-eq'Success'-and($script:Calls -join ',')-eq'Global preflight,Type exactly: HIGH,Restore point,Backup,Journal,Writer,Commit,Finalize'-and$script:Log[0]-match'26300.*authorization=Force.*services\.spooler') 'The writer runs after backup and journals its actual attempt on the unvalidated build.'
$cleanup=[pscustomobject]@{Id='cleanup.dev';Name='Mock cache cleanup';Risk=1;Restart=$false;Reversible=$false}
foreach($language in @('es','en')){
    $script:Language=$language
    $script:Reply=if($language-eq'es'){'ALTO'}else{'HIGH'}
    $script:Visible.Clear()
    $script:Log.Clear()
    $outcome=Invoke-ApplyExtremeSelection -Tweaks @($service,$cleanup)
    $noticePattern=if($language-eq'es'){'^La build 26300 de Windows .* build validada es la 26200\.$'}else{'^VSO7 has yet to validate Windows build 26300\. The last validated build is 26200\.$'}
    Assert-Test ($outcome.Status-eq'Success'-and@($script:Visible|Where-Object {$_-match$noticePattern}).Count-eq1-and@($script:Visible|Where-Object {$_-match'authorization='}).Count-eq0) ('One readable build notice is shown for the full selection in '+$language+'.')
    Assert-Test ($script:Log.Count-eq2-and$script:Log[0]-match'tweak=services\.spooler, risk=3'-and$script:Log[1]-match'tweak=cleanup\.dev, risk=1') ('Both executed tweaks keep their individual build audit entries in '+$language+'.')
}
$script:FailWriter=$true
$script:Calls.Clear()
$outcome=Invoke-ApplyExtremeSelection -Tweaks @($service)
Assert-Test ($outcome.RollbackStatus-eq'Complete'-and$script:Calls.Contains('Rollback')-and$script:Calls.Contains('Finalize')) 'Force still performs immediate rollback on execution failure.'

$wsl=@{Id='virtualization.wsl'}
Assert-Test (-not(Get-TweakUnavailableReasonVSO -Tweak $wsl)) 'WSL preflight accepts two stable features with one enabled.'
$fixtures.Features.Remove('VirtualMachinePlatform')
Assert-Test ((Get-TweakUnavailableReasonVSO -Tweak $wsl)-match'VirtualMachinePlatform') 'WSL preflight rejects a missing second feature.'
$hvci=@{Id='security.memoryIntegrity'}
Assert-Test (-not(Get-TweakUnavailableReasonVSO -Tweak $hvci)) 'Device Guard and registry preflight accept available components.'
$script:DeviceGuardKey=$false
Assert-Test ((Get-TweakUnavailableReasonVSO -Tweak $hvci)-match'Required registry key') 'An absent required HVCI registry key blocks the tweak.'
$fixtures.DeviceGuard=$false
Assert-Test ((Get-TweakUnavailableReasonVSO -Tweak $hvci)-match'Win32_DeviceGuard') 'An unavailable Device Guard API blocks the tweak independently of the build.'
$script:CanReadPower=$false
Assert-Test ((Get-TweakUnavailableReasonVSO -Tweak @{Id='power.usbSuspend'})-match'AC/DC') 'A failed Power API read blocks the tweak even when powercfg succeeds.'
$script:CanReadBcd=$false
Assert-Test ((Get-TweakUnavailableReasonVSO -Tweak @{Id='virtualization.hypervisorLaunchOff'})-match'BCD read failed') 'BCD must be readable even with BitLocker off.'
