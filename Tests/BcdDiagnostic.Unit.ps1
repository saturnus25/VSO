param([string]$SourcePath=(Join-Path (Split-Path -Parent $PSScriptRoot) 'VSO7.ps1'))

$ErrorActionPreference='Stop'
$tokens=$null; $errors=$null
$ast=[Management.Automation.Language.Parser]::ParseFile($SourcePath,[ref]$tokens,[ref]$errors)
if($errors.Count){throw ($errors -join [Environment]::NewLine)}
foreach($name in @('ConvertFrom-VSO7BcdDiagnosticLinesVSO','Get-VSO7BcdDiagnosticFindingsVSO','New-VSO7TuningFindingVSO',
    'Get-VSO7ConsoleTextVSO','Get-RiskNameVSO','Get-VSO7GuiRiskTextR44VSO')){
    $definition=$ast.Find({param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $name},$true)
    if($null-eq$definition){throw ('Missing production function '+$name)}
    . ([scriptblock]::Create($definition.Extent.Text))
}
function Check([bool]$Condition,[string]$Message){
    if(-not$Condition){throw $Message}
    Write-Output ('PASS '+$Message)
}

$script:Language='en'
$client=[pscustomobject]@{DepPolicy='OptIn';ProductType=1;LogicalProcessors=12;VisibleMemoryKiB=8192000;HypervisorPresent=$true}
foreach($sample in @(
    @{Value='OptIn';Risk=0;State='Normal'},
    @{Value='OptOut';Risk=0;State='ExpandedProtection'},
    @{Value='AlwaysOn';Risk=0;State='EnforcedProtection'},
    @{Value='AlwaysOff';Risk=3;State='DisabledProtection'}
)){
    $configured=ConvertFrom-VSO7BcdDiagnosticLinesVSO -Lines @('Windows Boot Loader','--------',('NX    '+$sample.Value+'  '))
    $nx=Get-VSO7BcdDiagnosticFindingsVSO -Configured $configured -Runtime @{ProductType=1;DepPolicy=$sample.Value}
    Check ($nx.Item-eq'nx'-and$nx.State-eq$sample.State-and$nx.Risk-eq$sample.Risk-and$nx.Configured-eq($sample.Value+' (explicit)')-and$nx.Effective-eq$sample.Value) ('Reports explicit '+$sample.Value+' with its documented significance and actual DEP.')
    if($sample.Risk-eq0){Check ($nx.RecommendationEn-eq'No action indicated.') ('No change is recommended for '+$sample.Value+'.')}
}
$nx=Get-VSO7BcdDiagnosticFindingsVSO -Runtime $client
Check ($nx.State-eq'ClientDefault'-and$nx.Configured-like'*OptIn client default*'-and$nx.Effective-eq'OptIn'-and$nx.Risk-eq0) 'An absent entry on Windows client is described separately from an explicit OptIn.'
$nx=Get-VSO7BcdDiagnosticFindingsVSO -Configured @{nx='OptIn'} -Runtime @{ProductType=1;DepPolicy='AlwaysOff'}
Check ($nx.State-eq'ConfiguredDiffersFromRuntime'-and$nx.Effective-eq'AlwaysOff'-and$nx.Risk-eq3) 'Effective disabled DEP is detected even with an explicit OptIn.'
$nx=Get-VSO7BcdDiagnosticFindingsVSO -Runtime @{ProductType=1;DepPolicy='OptOut'}
Check ($nx.State-eq'RuntimeDiffersFromClientDefault'-and$nx.Effective-eq'OptOut'-and$nx.Risk-eq0) 'The documented default never overrides a runtime observation.'
$nx=Get-VSO7BcdDiagnosticFindingsVSO -Runtime $client -ConfigurationAvailable:$false
Check ($nx.State-eq'ConfigurationUnavailable'-and$nx.Configured-eq'BCD entry unavailable'-and$nx.Effective-eq'OptIn') 'A failed store read still reports actual DEP and does not infer a missing entry.'
$nx=Get-VSO7BcdDiagnosticFindingsVSO -Configured @{nx='unexpected'}
Check ($nx.State-eq'Unknown'-and$nx.Risk-eq0-and$nx.Effective-eq'Runtime state unavailable') 'An unexpected BCD value does not claim an effective policy or a security issue.'
$nx=Get-VSO7BcdDiagnosticFindingsVSO -Runtime @{ProductType=3;DepPolicy='OptOut'}
Check ($nx.State-eq'NotExplicit'-and$nx.Configured-notlike'*client*') 'The Windows client default is not claimed for servers.'

$configured=@{
    useplatformclock='No';useplatformtick='Yes';disabledynamictick='Yes';tscsyncpolicy='Default'
    debug='Yes';bootdebug='No';onecpu='No';numproc='12';truncatememory='0x40000000';removememory='0'
    usefirmwarepcisettings='Yes';x2apicpolicy='Default';hypervisorlaunchtype='Auto';testsigning='No';nointegritychecks='Yes'
}
$byName=@{}
foreach($finding in @(Get-VSO7BcdDiagnosticFindingsVSO -Configured $configured -Runtime $client)){$byName[$finding.Item]=$finding}
Check ($byName.Count-eq($configured.Count+1)) 'Every monitored BCD parameter has a specific finding.'
foreach($name in @('useplatformclock','bootdebug','onecpu','testsigning')){
    Check ($byName[$name].Risk-eq0-and$byName[$name].State-eq'ExplicitDisabled') ($name+' set to No is informational.')
}
foreach($name in @('tscsyncpolicy','x2apicpolicy')){
    Check ($byName[$name].Risk-eq0-and$byName[$name].State-eq'ExplicitDefault') ($name+' set to Default is informational.')
}
foreach($name in @('useplatformtick','disabledynamictick','debug')){
    Check ($byName[$name].Risk-eq1-and$byName[$name].Effective-eq'Runtime state unavailable') ($name+' explains the requested behavior without asserting it is active.')
}
Check ($byName.usefirmwarepcisettings.Risk-eq0-and$byName.usefirmwarepcisettings.WhyEn-like'*firmware*') 'Firmware PCI resource selection is explained without a security warning.'
Check ($byName.numproc.WhyEn-like'*12 processors*'-and$byName.numproc.Effective-like'12 logical*') 'The processor limit and logical processors visible at runtime are distinct.'
Check ($byName.truncatememory.WhyEn-like'*1073741824 bytes*'-and$byName.truncatememory.Effective-like'*MiB of memory visible*') 'Hexadecimal memory thresholds use bytes and visible RAM is measured separately.'
Check ($byName.removememory.State-eq'ExplicitNoReduction'-and$byName.removememory.Risk-eq0) 'An explicit zero memory reduction is neutral.'
Check ($byName.hypervisorlaunchtype.Risk-eq0-and$byName.hypervisorlaunchtype.Effective-eq'Windows reports a hypervisor present') 'Automatic hypervisor launch is neutral and runtime presence is reported separately.'
Check ($byName.nointegritychecks.Risk-eq3) 'A request to disable integrity checking is a high security risk.'
$additional=@{}
foreach($finding in @(Get-VSO7BcdDiagnosticFindingsVSO -Configured @{testsigning='Yes';x2apicpolicy='Disable';tscsyncpolicy='Enhanced';numproc='-1';removememory='256';hypervisorlaunchtype='Off'})){
    $additional[$finding.Item]=$finding
}
Check ($additional.testsigning.Risk-eq3-and$additional.x2apicpolicy.Risk-eq0-and$additional.tscsyncpolicy.State-eq'DebugConfiguration') 'Test signing, APIC mode and TSC debugging retain distinct interpretations.'
Check ($additional.numproc.State-eq'Unknown'-and$additional.numproc.Risk-eq0-and$additional.removememory.WhyEn-like'*256 MB*') 'An invalid CPU cap is neutral and the documented memory reduction unit is shown.'
Check ($additional.hypervisorlaunchtype.State-eq'HypervisorLaunchDisabled'-and$additional.hypervisorlaunchtype.Effective-eq'Runtime state unavailable') 'Off is explained without claiming the running hypervisor is absent.'

Check ((Get-RiskNameVSO 0)-eq'INFORMATION'-and(Get-VSO7GuiRiskTextR44VSO 0)-eq'Information') 'Console and GUI label neutral findings as information in English.'
$script:Language='es'
$nx=Get-VSO7BcdDiagnosticFindingsVSO -Configured @{nx='OptIn'} -Runtime $client
Check ((Get-RiskNameVSO 0)-eq'INFORMATIVO'-and(Get-VSO7GuiRiskTextR44VSO 0)-eq'Informativo'-and$nx.Configured-eq('OptIn (expl'+[char]0xED+'cito)')) 'Console and GUI render neutral findings and source in Spanish.'
