param([string]$SourcePath=(Join-Path (Split-Path -Parent $PSScriptRoot) 'VSO7.ps1'))

$ErrorActionPreference='Stop'
$tokens=$null; $errors=$null
$ast=[Management.Automation.Language.Parser]::ParseFile($SourcePath,[ref]$tokens,[ref]$errors)
if($errors.Count){throw ($errors -join [Environment]::NewLine)}
foreach($name in @('Get-VSO7ScheduledTaskXmlFingerprintsR76VSO','Get-VSO7RegisteredTaskSnapshotVSO','Get-VSO7ScheduledTaskSnapshotVSO',
    'Set-VSO7ScheduledTaskEnabledVSO','Test-VSO7ScheduledTaskStoredFingerprintVSO','Restore-VSO7NativeScheduledTaskEntryVSO','Get-VSO7RecoveryOwnershipDecisionVSO')){
    $definition=$ast.Find({param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $name},$true)
    . ([scriptblock]::Create($definition.Extent.Text))
}
function Check([bool]$Condition,[string]$Message){if(-not$Condition){throw $Message}; Write-Output ('PASS '+$Message)}
function Reject([scriptblock]$Operation,[string]$Message){
    $failed=$false
    try{& $Operation|Out-Null}catch{$failed=$true}
    Check $failed $Message
}

$ns='http://schemas.microsoft.com/windows/2004/02/mit/task'
$xml='<Task xmlns="'+$ns+'"><Settings><Hidden>true</Hidden></Settings><Actions><Exec><Command>fixture.exe</Command></Exec></Actions></Task>'
$default=Get-VSO7ScheduledTaskXmlFingerprintsR76VSO $xml
Check ($default.Enabled) 'Optional Settings/Enabled defaults to true.'
foreach($sample in @(@{Text='true';Expected=$true},@{Text=' false ';Expected=$false},@{Text='1';Expected=$true},@{Text='0';Expected=$false},@{Text='';Expected=$true})){
    $new=Get-VSO7ScheduledTaskXmlFingerprintsR76VSO ($xml.Replace('</Settings>',('<Enabled>'+ $sample.Text+'</Enabled></Settings>')))
    Check ($new.Enabled-eq$sample.Expected-and$new.DefinitionCoreSha256-ceq$default.DefinitionCoreSha256-and$new.DefinitionSha256-cne$default.DefinitionSha256) ('Reads XML Boolean ['+$sample.Text+'] and protects the remainder of the definition.')
}
$noSettings=$xml.Replace('<Settings><Hidden>true</Hidden></Settings>','')
$onlyEnabled=$xml.Replace('<Hidden>true</Hidden>','<Enabled>false</Enabled>')
$noSettingsFp=Get-VSO7ScheduledTaskXmlFingerprintsR76VSO $noSettings
Check ($noSettingsFp.Enabled-and$noSettingsFp.DefinitionCoreSha256-ceq(Get-VSO7ScheduledTaskXmlFingerprintsR76VSO $onlyEnabled).DefinitionCoreSha256) 'Missing optional Settings and a flag-only Settings have the same guarded core.'
$prefixed='<t:Task xmlns:t="'+$ns+'" xmlns:d="urn:fixture"><t:Settings><d:Enabled>false</d:Enabled><t:Enabled>0</t:Enabled></t:Settings></t:Task>'
Check (-not(Get-VSO7ScheduledTaskXmlFingerprintsR76VSO $prefixed).Enabled) 'A prefixed scheduler flag is recognized by URI, not by prefix.'
Check ((Get-VSO7ScheduledTaskXmlFingerprintsR76VSO ($prefixed.Replace('<t:Enabled>0</t:Enabled>',''))).Enabled) 'A foreign Enabled element cannot override the scheduler default.'
Check ((Get-VSO7ScheduledTaskXmlFingerprintsR76VSO '<Task><Settings/></Task>').Enabled) 'Unqualified historical XML retains the optional default.'
$trigger=$xml.Replace('<Settings>','<Triggers><BootTrigger><Enabled>false</Enabled></BootTrigger></Triggers><Settings>')
Check ((Get-VSO7ScheduledTaskXmlFingerprintsR76VSO $trigger).DefinitionCoreSha256-cne(Get-VSO7ScheduledTaskXmlFingerprintsR76VSO ($trigger.Replace('<Enabled>false</Enabled>','<Enabled>true</Enabled>'))).DefinitionCoreSha256) 'Trigger Enabled remains part of the guarded definition.'
Reject {Get-VSO7ScheduledTaskXmlFingerprintsR76VSO ($xml.Replace('</Settings>','<Enabled>true</Enabled><Enabled>false</Enabled></Settings>'))} 'Duplicate scheduler Enabled elements are rejected.'
Reject {Get-VSO7ScheduledTaskXmlFingerprintsR76VSO ($xml.Replace('</Settings>','</Settings><Settings/>'))} 'Duplicate Settings elements are rejected even without any flags.'
Reject {Get-VSO7ScheduledTaskXmlFingerprintsR76VSO ($xml.Replace('</Settings>','<Enabled>maybe</Enabled></Settings>'))} 'Invalid XML Boolean is rejected.'
Reject {Get-VSO7ScheduledTaskXmlFingerprintsR76VSO ($xml.Replace('</Settings>','<Enabled><Extra/>true</Enabled></Settings>'))} 'Nested contents in the Boolean are rejected.'
Reject {Get-VSO7ScheduledTaskXmlFingerprintsR76VSO '<Task xmlns="urn:not-the-scheduler"/>'} 'Foreign task roots are rejected.'
Reject {Get-VSO7ScheduledTaskXmlFingerprintsR76VSO '<Task><Settings></Task>'} 'Malformed XML is rejected.'
Reject {Get-VSO7ScheduledTaskXmlFingerprintsR76VSO ('<!DOCTYPE Task [<!ENTITY flag "true">]>'+$xml)} 'DTD processing is prohibited.'

# The prior journal format preserves the location of the Enabled marker.
$legacyXml=$xml.Replace('<Hidden>','<Enabled>__VSO7_TASK_ENABLED__</Enabled><Hidden>')
$legacyDoc=New-Object Xml.XmlDocument
$legacyDoc.LoadXml($legacyXml)
$sha=[Security.Cryptography.SHA256]::Create()
try{$legacyHash=([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($legacyDoc.OuterXml))).Replace('-',''))}finally{$sha.Dispose()}
Check ($default.LegacyDefinitionCoreSha256-ccontains$legacyHash) 'An omitted global flag can still match the old journal definition.'

$script:Enabled=$true
$script:Writes=0
$script:TaskXml=$xml
function Get-VSO7RegisteredTaskVSO {
    param($TaskPath,$TaskName)
    $task=[pscustomobject]@{Path=$TaskPath.TrimEnd('\')+'\'+$TaskName;State=4}
    $task|Add-Member -MemberType ScriptProperty -Name Xml -Value {return $script:TaskXml}
    $task|Add-Member -MemberType ScriptProperty -Name Enabled -Value {return $script:Enabled} -SecondValue {
        param($v)
        $script:Writes++
        $script:Enabled=[bool]$v
    }
    return $task
}
$location=@{TaskPath='\Fixture\';TaskName='Task'}
$snapshot=Get-VSO7ScheduledTaskSnapshotVSO @location
Set-VSO7ScheduledTaskEnabledVSO @location -Enabled $false -Expected $snapshot
$disabled=Get-VSO7ScheduledTaskSnapshotVSO @location
Check ($script:Writes-eq1-and-not$disabled.Enabled-and$disabled.State-eq'Running'-and$disabled.DefinitionSha256-ceq$snapshot.DefinitionSha256) 'The native Enabled property is used without changing XML or relying on runtime activity.'
Set-VSO7ScheduledTaskEnabledVSO @location -Enabled $false -Expected $disabled
Check ($script:Writes-eq1) 'The native setter does not write an unchanged state.'
$script:TaskXml=$xml.Replace('fixture.exe','drift.exe')
Reject {Set-VSO7ScheduledTaskEnabledVSO @location -Enabled $true -Expected $disabled} 'A configuration change before the setter blocks the write.'
Check ($script:Writes-eq1) 'Definition drift did not call the native property setter.'
$script:TaskXml=$xml
$script:Enabled=$true
$oldEntry=[pscustomobject]@{TaskPath='\Fixture\';TaskName='Task';Enabled=$false;IntendedEnabled=$true;AppliedEnabled=$null;Status='Pending';BaselineDefinitionCoreSha256=$legacyHash}
Check ((Restore-VSO7NativeScheduledTaskEntryVSO -Entry $oldEntry)-and-not$script:Enabled-and$script:Writes-eq2) 'Recovery restores a historical Pending entry even when enabled XML omits the flag.'
