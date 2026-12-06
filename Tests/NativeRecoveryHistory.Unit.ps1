param([string]$SourcePath=(Join-Path (Split-Path -Parent $PSScriptRoot) 'VSO7.ps1'))

$ErrorActionPreference='Stop'
$tokens=$null; $errors=$null
$ast=[Management.Automation.Language.Parser]::ParseFile($SourcePath,[ref]$tokens,[ref]$errors)
if($errors.Count){throw ($errors -join [Environment]::NewLine)}

$names=@(
    'Assert-VSO7NativeOwnershipAvailableVSO', 'Get-VSO7KnownInternalNativeOwnershipIdsVSO',
    'Test-VSO7NativeFeatureOwnsActiveTargetVSO','Get-VSO7NativeEntryTargetClaimsVSO',
    'Get-VSO7NativeFeatureStaticTargetClaimsVSO','Test-VSO7NativeTargetClaimOverlapVSO',
    'ConvertTo-VSO7CanonicalOwnershipRegistryPathVSO','Assert-VSO7NativeBatchTargetClaimsVSO',
    'Get-VSO7NativeFeaturePreflightSnapshotVSO','Test-VSO7NativeFeaturePreflightMatchVSO',
    'Get-VSO7NativeSessionIdVSO','Get-VSO7NativeRecoveryOrderVSO','Get-VSO7NativeActiveTargetIndexVSO',
    'Test-VSO7NativePreviousTargetStateVSO','Add-VSO7NativePreviousTargetsVSO','Add-VSO7NativeJournalEntryVSO',
    'Get-VSO7NativeBackupSessionsVSO','Get-VSO7NativeBackupInventoryVSO','New-VSO7NativeBackupSessionVSO',
    'Save-VSO7NativeBackupSessionVSO','ConvertTo-VSO7NativeBackupSessionPersistObjectVSO',
    'ConvertTo-VSO7NativeDesiredRegistrySnapshotVSO','Test-VSO7NativeRegistrySnapshotEqualVSO',
    'Add-VSO7NativeValueBackupVSO','Invoke-VSO7NativeRegistryOperationVSO','Invoke-VSO7NativeTweaksVSO',
    'ConvertTo-VSO7ValidatedNativeBackupSessionVSO','ConvertTo-VSO7NormalizedSchema2EntryVSO',
    'Get-VSO7NativeBackupEntryExpectedKeyVSO','Assert-VSO7NativeBackupEntryShapeVSO','Assert-VSO7NativeBackupEntrySemanticsVSO',
    'Restore-VSO7NativeBackupSessionVSO','Restore-VSO7NativeRegistryValueEntryVSO','Get-VSO7RecoveryOwnershipDecisionVSO',
    'Test-VSO7RegistryKindName','Test-VSO7RegistryJsonValueShape','Test-RegistryValueEqualVSO',
    'Test-VSO7JsonInteger','Test-VSO7JsonOptionalStringVSO','Test-VSO7JsonStringArrayVSO',
    'Invoke-VSO7NativePowerSettingOperationVSO','Add-VSO7NativePowerSettingBackupVSO','Restore-VSO7NativePowerEntryVSO','Test-VSO7PowerSchemeGuid',
    'Invoke-VSO7NativeGlobalOffloadOperationVSO','Add-VSO7NativeGlobalOffloadBackupVSO','Restore-VSO7NativeGlobalOffloadEntryVSO',
    'Invoke-VSO7NativeScheduledTaskOperationVSO','Add-VSO7NativeScheduledTaskBackupVSO','Restore-VSO7NativeScheduledTaskEntryVSO',
    'Get-VSO7ScheduledTaskOperationDesiredStateVSO','Test-VSO7ScheduledTaskStoredFingerprintVSO','Get-VSO7ScheduledTaskXmlFingerprintsR76VSO'
)
foreach($name in $names){
    $definition=$ast.Find({param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $name},$true)
    if($null-eq$definition){throw ('Missing production function '+$name)}
    . ([scriptblock]::Create($definition.Extent.Text))
}

function Assert-Test([bool]$Condition,[string]$Message){
    if(-not$Condition){throw ($Message+' Last log: '+$script:LastLog)}
    Write-Output ('PASS '+$Message)
}

# The real apply, validation, serialization and recovery paths operate on synthetic
# providers. The only persisted writes are journals under this temporary directory.
$tempRoot=[IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\')
$script:Root=Join-Path $tempRoot ('VSO7.NativeHistory.'+[guid]::NewGuid().ToString('N'))
$script:Version='7.0.0'; $script:NativeJournalRevision=28
$script:Registry=@{}; $script:Power=@{}; $script:Writes=0; $script:Offload='Enabled'; $script:TaskEnabled=$true
$script:Scheme='11111111-1111-1111-1111-111111111111'; $script:SecondScheme='22222222-2222-2222-2222-222222222222'
$script:Power[$script:Scheme]=@{AC=10;DC=20}
$script:Power[$script:SecondScheme]=@{AC=100;DC=200}
function Protect-VSO7SecureDirectory {param($Path); [void][IO.Directory]::CreateDirectory($Path); return $Path}
function Get-VSO7NativeBackupRootVSO {return (Protect-VSO7SecureDirectory -Path $script:Root)}
function Commit-VSO7AtomicFileVSO {param($SourcePath,$DestinationPath); Move-Item -LiteralPath $SourcePath -Destination $DestinationPath -Force}
function Test-VSO7NativeResourceIntegrityVSO {return $true}
function Assert-VSO7NativeFeatureSelectionVSO {return $true}
function Save-VSO7LastAppliedSelectionR76VSO {}
function Write-VSO7Log {param($Message,$Level); $script:LastLog=$Message}
function Write-VSOHost {}
function Get-VSO7NativeDataVSO {return [pscustomobject]@{Features=$script:Definitions}}
function Get-VSO7FeatureCatalogVSO {return $script:Catalog}
function Get-VSO7NativeRegistrySnapshotVSO {
    param($Path,$Name)
    $key=$Path+'|'+$Name
    if(-not$script:Registry.ContainsKey($key)){return [pscustomobject]@{Exists=$false;Kind=$null;Value=$null}}
    return [pscustomobject]@{Exists=$true;Kind='DWord';Value=[int]$script:Registry[$key]}
}
function Set-VSO7NativeRegistryValueRawVSO {
    param($Path,$Name,$Kind,$Value)
    $script:Writes++
    if($script:FailWrite-eq$Name){throw 'Synthetic setter interruption'}
    $script:Registry[$Path+'|'+$Name]=[int]$Value
}
function Remove-VSO7NativeRegistryValueRawVSO {param($Path,$Name); $script:Writes++; $script:Registry.Remove($Path+'|'+$Name)}
function Get-ActivePowerSchemeGuid {return $script:Scheme}
function Get-PowerAliasGuidVSO {param($Alias); return $Alias}
function Get-VSO7NativePowerSettingSnapshotVSO {
    param($SubGroupAlias,$SettingAlias,$SchemeGuid=$script:Scheme)
    return [pscustomobject]@{SchemeGuid=$SchemeGuid;SubGroupAlias=$SubGroupAlias;SettingAlias=$SettingAlias;AC=[int]$script:Power[$SchemeGuid].AC;DC=[int]$script:Power[$SchemeGuid].DC;Provider='Synthetic'}
}
function Invoke-NativeCommandVSO {
    param($FilePath,$Arguments)
    $script:Writes++
    if($Arguments[0]-eq'/setacvalueindex'){$script:Power[$Arguments[1]].AC=[int]$Arguments[4]}
    elseif($Arguments[0]-eq'/setdcvalueindex'){$script:Power[$Arguments[1]].DC=[int]$Arguments[4]}
    elseif($Arguments[0]-ne'/setactive'){throw 'Unexpected synthetic power command'}
}
function Get-VSO7GlobalOffloadStateVSO {return $script:Offload}
function Set-VSO7GlobalOffloadStateVSO {param($Property,$Value);$script:Writes++;$script:Offload=$Value}
function Get-VSO7ScheduledTaskSnapshotVSO {
    param($TaskPath,$TaskName)
    $flag=if($script:TaskEnabled){'<Enabled>true</Enabled>'}else{'<Enabled>false</Enabled>'}
    if($TaskName-eq'InvalidTask'-or($TaskName-eq'LateTask'-and$script:Registry.ContainsKey($script:Path+'|Shared'))){
        $flag+='<Enabled>false</Enabled>'
    }
    $xml='<Task xmlns="http://schemas.microsoft.com/windows/2004/02/mit/task"><Settings>'+$flag+'</Settings></Task>'
    $fingerprints=Get-VSO7ScheduledTaskXmlFingerprintsR76VSO -Xml $xml
    $state=if($script:TaskRuntimeState){$script:TaskRuntimeState}elseif($script:TaskEnabled){'Ready'}else{'Disabled'}
    return [pscustomobject]@{
        TaskPath=$TaskPath;TaskName=$TaskName;State=$state;Enabled=$fingerprints.Enabled
        DefinitionSha256=$fingerprints.DefinitionSha256;DefinitionCoreSha256=$fingerprints.DefinitionCoreSha256
        LegacyDefinitionCoreSha256=$fingerprints.LegacyDefinitionCoreSha256
    }
}
function Set-VSO7ScheduledTaskEnabledVSO {param($TaskPath,$TaskName,$Enabled,$Expected);$script:Writes++;$script:TaskEnabled=$Enabled}

function New-TestRegistryOp($Name,$Value){
    return [pscustomobject]@{Action='SetValue';Path=$script:Path;Name=$Name;Kind='DWord';Value=$Value}
}
function Add-TestDefinition($Id,$Mode,[array]$Operations,[string]$Group=''){
    $script:Definitions+=,[pscustomobject]@{FeatureId=$Id;Mode=$Mode;Apply=$Operations}
    $script:Catalog+=,[pscustomobject]@{FeatureId=$Id;ConflictsWith=@();MutuallyExclusiveGroup=$Group}
}
function Get-TestActiveSession($Id){
    $matches=@(Get-VSO7NativeBackupSessionsVSO|Where-Object {$_.Status-ne'Restored'-and$_.Features-contains$Id-and$_.Entries.Count})
    if($matches.Count-ne1){throw ('Expected one active session for '+$Id)}
    return $matches[0]
}

try{
    $script:Path='HKEY_CURRENT_USER\Software\VSO7Fixture'
    Add-TestDefinition 'KeepVisible' 'Registry' @((New-TestRegistryOp ShowCopilotButton 1)) 'CopilotVisibility'
    Add-TestDefinition 'HideButton' 'Registry' @((New-TestRegistryOp ShowCopilotButton 0),(New-TestRegistryOp OtherSetting 2)) 'CopilotVisibility'
    Add-TestDefinition 'KeepHidden' 'Registry' @((New-TestRegistryOp ShowCopilotButton 0),(New-TestRegistryOp ExtraSetting 3))
    Add-TestDefinition 'SetAgain' 'Registry' @((New-TestRegistryOp ShowCopilotButton 0))
    Add-TestDefinition 'ThirdValue' 'Registry' @((New-TestRegistryOp ShowCopilotButton 7))

    $script:Registry[$script:Path+'|ShowCopilotButton']=9
    $script:NativeJournalRevision=26
    Assert-Test (Invoke-VSO7NativeTweaksVSO -Features @('KeepVisible')) 'A historical R26 journal captures the first Registry value.'
    $script:NativeJournalRevision=28
    $original=Get-TestActiveSession 'KeepVisible'
    $originalFile=Join-Path $original.Directory 'state.json'
    $originalHash=(Get-FileHash -LiteralPath $originalFile).Hash
    $before=$script:Writes
    Assert-Test ((Invoke-VSO7NativeTweaksVSO -Features @('KeepVisible'))-and$script:Writes-eq$before) 'An already satisfied target succeeds idempotently without writing.'
    Assert-Test (Invoke-VSO7NativeTweaksVSO -Features @('HideButton')) 'Updating a backed-up target does not block the rest of the operation.'
    $second=Get-TestActiveSession 'HideButton'
    $transition=@($second.Entries|Where-Object Name -eq 'ShowCopilotButton')[0]
    Assert-Test ($transition.Value-eq1-and$transition.AppliedValue-eq0-and$transition.PreviousTargets[0].SessionId-eq(Get-VSO7NativeSessionIdVSO -Session $original)-and(Get-FileHash -LiteralPath $originalFile).Hash-eq$originalHash) 'The new transition references the untouched original journal.'
    $persisted=Get-Content -LiteralPath (Join-Path $second.Directory 'state.json') -Raw|ConvertFrom-Json
    Assert-Test ($persisted.Entries.Count-eq1-and$persisted.Entries[0].Name-eq'OtherSetting'-and$persisted.TargetHistory.Count-eq1-and$persisted.TargetHistory[0].Change.Name-eq'ShowCopilotButton') 'Only the new target gets an original backup; the shared target is stored in history.'
    $persisted.TargetHistory[0].Change.PreviousTargets[0].SessionId='MissingFixtureJournal'
    $orphan=ConvertTo-VSO7ValidatedNativeBackupSessionVSO -Object $persisted -Directory $second.Directory
    $blocked=$false
    try{[void](Get-VSO7NativeRecoveryOrderVSO -Sessions @($original,$orphan))}catch{$blocked=$_.Exception.Message-match'dependencia ausente'}
    Assert-Test $blocked 'An orphaned history reference cannot be used to calculate recovery order.'
    $blocked=$false
    try{[void](Restore-VSO7NativeBackupSessionVSO -Session $original)}catch{$blocked=$_.Exception.Message-match'sesion posterior'}
    Assert-Test ($blocked-and$script:Registry[$script:Path+'|ShowCopilotButton']-eq0) 'Restoring the original before its dependent leaves the system untouched.'
    Assert-Test ((Invoke-VSO7NativeTweaksVSO -Features @('KeepHidden'))-and$script:Registry[$script:Path+'|ExtraSetting']-eq3) 'A shared no-op skips only the satisfied target and applies the remaining target.'
    $third=Get-TestActiveSession 'KeepHidden'
    Assert-Test ($third.Entries.Count-eq1-and$third.Entries[0].Name-eq'ExtraSetting') 'A no-op creates no redundant backup entry.'
    $script:Registry[$script:Path+'|ShowCopilotButton']=8
    $before=$script:Writes
    Assert-Test (-not(Invoke-VSO7NativeTweaksVSO -Features @('ThirdValue'))-and$script:Writes-eq$before-and$script:Registry[$script:Path+'|ShowCopilotButton']-eq8) 'External Registry drift remains protected.'
    $script:Registry[$script:Path+'|ShowCopilotButton']=0

    # Store another operation after a simulated clock correction. Links, not wall-clock order, determine rollback.
    Assert-Test (Invoke-VSO7NativeTweaksVSO -Features @('ThirdValue')) 'A third modification extends the same Recovery chain.'
    $latest=Get-TestActiveSession 'ThirdValue'
    $latest.CreatedAt='2020-01-01T00:00:00Z'; Save-VSO7NativeBackupSessionVSO -Session $latest
    $ordered=@(Get-VSO7NativeRecoveryOrderVSO -Sessions @(Get-VSO7NativeBackupSessionsVSO))
    $orderIds=@($ordered|ForEach-Object {Get-VSO7NativeSessionIdVSO -Session $_})
    Assert-Test ([array]::IndexOf($orderIds,(Get-VSO7NativeSessionIdVSO -Session $latest))-lt[array]::IndexOf($orderIds,(Get-VSO7NativeSessionIdVSO -Session $second))) 'Recovery order follows dependencies even with a newer change timestamped earlier.'
    foreach($session in $ordered){Assert-Test (Restore-VSO7NativeBackupSessionVSO -Session $session) ('Rollback succeeds for '+($session.Features -join ', '))}
    Assert-Test ($script:Registry[$script:Path+'|ShowCopilotButton']-eq9-and-not$script:Registry.ContainsKey($script:Path+'|OtherSetting')-and-not$script:Registry.ContainsKey($script:Path+'|ExtraSetting')) 'Rollback restores the first baseline and both originally absent values.'

    # Use the same target twice in a preflighted batch, then change another target in a later feature.
    Add-TestDefinition 'PlanFirst' 'Registry' @((New-TestRegistryOp Shared 4))
    Add-TestDefinition 'PlanSecond' 'Registry' @((New-TestRegistryOp Shared 4),(New-TestRegistryOp PlanExtra 5))
    $baseline=@(Get-VSO7NativeFeaturePreflightSnapshotVSO -FeatureId 'PlanFirst';Get-VSO7NativeFeaturePreflightSnapshotVSO -FeatureId 'PlanSecond')
    $before=$script:Writes
    Assert-Test ((Invoke-VSO7NativeTweaksVSO -Features @('PlanFirst','PlanSecond') -PreflightBaselines $baseline)-and$script:Writes-eq($before+2)) 'A preflighted batch applies a shared value once and still writes the later independent target.'
    $plan=Get-TestActiveSession 'PlanFirst'
    Assert-Test ($plan.Entries.Count-eq2-and(Restore-VSO7NativeBackupSessionVSO -Session $plan)) 'The preflighted batch has one recoverable entry per changed target.'

    Add-TestDefinition 'InvalidTaskFeature' 'ScheduledTaskState' @([pscustomobject]@{Action='DisableTask';TaskPath='\Fixture\';TaskName='InvalidTask'})
    Add-TestDefinition 'LateTaskFeature' 'ScheduledTaskState' @([pscustomobject]@{Action='DisableTask';TaskPath='\Fixture\';TaskName='LateTask'})
    $before=$script:Writes
    Assert-Test ((-not(Invoke-VSO7NativeTweaksVSO -Features @('PlanFirst','InvalidTaskFeature')))-and$script:Writes-eq$before-and-not$script:Registry.ContainsKey($script:Path+'|Shared')) 'A later invalid task definition rejects the entire mixed batch before any write.'
    Assert-Test ((-not(Invoke-VSO7NativeTweaksVSO -Features @('PlanFirst','LateTaskFeature')))-and$script:Writes-eq($before+2)-and-not$script:Registry.ContainsKey($script:Path+'|Shared')-and$script:TaskEnabled) 'A task that becomes invalid after preflight leaves the task untouched and rolls back an earlier Registry write.'

    # A failed write after its transition was persisted can be retried after Recovery.
    Assert-Test (Invoke-VSO7NativeTweaksVSO -Features @('KeepVisible')) 'A fresh transaction can reuse the restored target.'
    $script:FailWrite='ShowCopilotButton'
    Assert-Test (-not(Invoke-VSO7NativeTweaksVSO -Features @('HideButton'))) 'An interrupted transition reports failure.'
    $script:FailWrite=$null
    $partial=Get-TestActiveSession 'HideButton'
    Assert-Test ($partial.Status-eq'Partial'-and$partial.Entries[0].PreviousTargets.Count-eq1-and(Restore-VSO7NativeBackupSessionVSO -Session $partial)) 'A pending transition retains its link and rolls back safely without applying the intended value.'
    Assert-Test (Restore-VSO7NativeBackupSessionVSO -Session (Get-TestActiveSession 'KeepVisible')) 'The original is restorable after interrupted revision recovery.'

    Add-TestDefinition 'PowerFirst' 'PowerSetting' @([pscustomobject]@{Action='SetPowerSetting';SubGroupAlias='SUB_PROCESSOR';SettingAlias='PERFEPP';AC=12;DC='Preserve'})
    Add-TestDefinition 'PowerSecond' 'PowerSetting' @([pscustomobject]@{Action='SetPowerSetting';SubGroupAlias='SUB_PROCESSOR';SettingAlias='PERFEPP';AC=14;DC=24})
    Assert-Test (Invoke-VSO7NativeTweaksVSO -Features @('PowerFirst')) 'A power write backs up only the changed AC side.'
    Assert-Test (Invoke-VSO7NativeTweaksVSO -Features @('PowerSecond')) 'AC can be updated while the new DC change acquires its own baseline.'
    $powerSecond=Get-TestActiveSession 'PowerSecond'
    Assert-Test ($powerSecond.Entries[0].PreviousTargets.Count-eq1-and$powerSecond.Entries[0].PreviousTargets[0].Claim.EndsWith('|AC')-and$powerSecond.Entries[0].DC-eq20) 'Power dependencies are scoped to the side actually shared.'
    $before=$script:Writes
    Assert-Test ((Invoke-VSO7NativeTweaksVSO -Features @('PowerSecond'))-and$script:Writes-eq$before) 'An identical power request skips powercfg and scheme reactivation.'
    $script:Scheme=$script:SecondScheme
    Assert-Test (Invoke-VSO7NativeTweaksVSO -Features @('PowerFirst')) 'The same setting in another power scheme has independent ownership.'
    $independent=@(Get-VSO7NativeBackupSessionsVSO|Where-Object {$_.Status-eq'Applied'-and$_.Features-contains'PowerFirst'-and$_.Entries[0].SchemeGuid-eq$script:SecondScheme})[0]
    Assert-Test (-not$independent.Entries[0].PreviousTargets-and(Restore-VSO7NativeBackupSessionVSO -Session $independent)) 'An independent scheme can be restored while the first chain is active.'
    Assert-Test ((Restore-VSO7NativeBackupSessionVSO -Session $powerSecond)-and(Restore-VSO7NativeBackupSessionVSO -Session (Get-TestActiveSession 'PowerFirst'))-and$script:Power['11111111-1111-1111-1111-111111111111'].AC-eq10-and$script:Power['11111111-1111-1111-1111-111111111111'].DC-eq20) 'Power recovery restores each side and scheme independently.'

    Add-TestDefinition 'PowerAc' 'PowerSetting' @([pscustomobject]@{Action='SetPowerSetting';SubGroupAlias='SUB_PROCESSOR';SettingAlias='PERFEPP';AC=16;DC='Preserve'})
    Add-TestDefinition 'PowerDc' 'PowerSetting' @([pscustomobject]@{Action='SetPowerSetting';SubGroupAlias='SUB_PROCESSOR';SettingAlias='PERFEPP';AC='Preserve';DC=26})
    Assert-Test (Invoke-VSO7NativeTweaksVSO -Features @('PowerFirst')) 'A prior AC backup is in place before the next batch.'
    $baseline=@(Get-VSO7NativeFeaturePreflightSnapshotVSO -FeatureId 'PowerAc';Get-VSO7NativeFeaturePreflightSnapshotVSO -FeatureId 'PowerDc')
    Assert-Test (Invoke-VSO7NativeTweaksVSO -Features @('PowerAc','PowerDc') -PreflightBaselines $baseline) 'A preflighted batch can add DC after revising a shared AC value.'
    $merged=Get-TestActiveSession 'PowerDc'
    Assert-Test ($merged.Entries.Count-eq1-and$merged.Entries[0].OwnsAC-and$merged.Entries[0].OwnsDC-and$merged.Entries[0].PreviousTargets.Count-eq1-and$merged.FeatureResults[1].Status-eq'Applied') 'A merged power entry retains the shared rollback link and records both feature results.'
    Assert-Test ((Restore-VSO7NativeBackupSessionVSO -Session $merged)-and(Restore-VSO7NativeBackupSessionVSO -Session (Get-TestActiveSession 'PowerFirst'))) 'Merged power changes unwind in the correct order.'

    Add-TestDefinition 'OffloadOff' 'NetOffloadGlobal' @([pscustomobject]@{Action='SetGlobalOffload';Property='ReceiveSideScaling';Value='Disabled'})
    Add-TestDefinition 'OffloadOn' 'NetOffloadGlobal' @([pscustomobject]@{Action='SetGlobalOffload';Property='ReceiveSideScaling';Value='Enabled'})
    Assert-Test ((Invoke-VSO7NativeTweaksVSO -Features @('OffloadOff'))-and(Invoke-VSO7NativeTweaksVSO -Features @('OffloadOn'))) 'The same reuse path works for a networking provider.'
    $blocked=$false
    try{[void](Restore-VSO7NativeBackupSessionVSO -Session (Get-TestActiveSession 'OffloadOff'))}catch{$blocked=$_.Exception.Message-match'sesion posterior'}
    Assert-Test ($blocked-and$script:Offload-eq'Enabled') 'An older backup remains protected even when the latest value equals the original baseline.'
    Assert-Test ((Restore-VSO7NativeBackupSessionVSO -Session (Get-TestActiveSession 'OffloadOn'))-and$script:Offload-eq'Disabled'-and(Restore-VSO7NativeBackupSessionVSO -Session (Get-TestActiveSession 'OffloadOff'))-and$script:Offload-eq'Enabled') 'Networking recovery unwinds to the original setting.'

    Add-TestDefinition 'TaskOff' 'ScheduledTaskState' @([pscustomobject]@{Action='DisableTask';TaskPath='\Fixture\';TaskName='Task'})
    Add-TestDefinition 'TaskOn' 'ScheduledTaskState' @([pscustomobject]@{Action='EnableTask';TaskPath='\Fixture\';TaskName='Task'})
    Add-TestDefinition 'TaskOffAlso' 'ScheduledTaskState' @([pscustomobject]@{Action='DisableTask';TaskPath='\Fixture\';TaskName='Task'})
    $baseline=@(Get-VSO7NativeFeaturePreflightSnapshotVSO -FeatureId 'TaskOff';Get-VSO7NativeFeaturePreflightSnapshotVSO -FeatureId 'TaskOffAlso')
    $script:TaskRuntimeState='Running'
    $before=$script:Writes
    Assert-Test ((Invoke-VSO7NativeTweaksVSO -Features @('TaskOff','TaskOffAlso') -PreflightBaselines $baseline)-and$script:Writes-eq($before+1)) 'Two features share a task write after runtime activity changes independently of Enabled.'
    $script:TaskRuntimeState=$null
    Assert-Test (Invoke-VSO7NativeTweaksVSO -Features @('TaskOn')) 'Scheduled task reuse verifies the stored definition before making another change.'
    $before=$script:Writes
    Assert-Test ((Invoke-VSO7NativeTweaksVSO -Features @('TaskOn'))-and$script:Writes-eq$before) 'An already enabled scheduled task needs no native write.'
    Assert-Test ((Restore-VSO7NativeBackupSessionVSO -Session (Get-TestActiveSession 'TaskOn'))-and-not$script:TaskEnabled-and(Restore-VSO7NativeBackupSessionVSO -Session (Get-TestActiveSession 'TaskOff'))-and$script:TaskEnabled) 'Task recovery returns to the original verified definition and state.'
}finally{
    $resolved=[IO.Path]::GetFullPath($script:Root)
    if($resolved.StartsWith($tempRoot+'\VSO7.NativeHistory.',[StringComparison]::OrdinalIgnoreCase)-and(Test-Path -LiteralPath $resolved -PathType Container)){
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
}
