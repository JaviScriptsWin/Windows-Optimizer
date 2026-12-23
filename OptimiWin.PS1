#requires -Version 5.1
<#
OptiWin.PS1 -Version PowerShell del script original en Visual Basic Script
Mantiene el menu y las opciones del original. Las operaciones destructivas
conservan confirmaciones explicitas. Ejecutar en Windows PowerShell 5.1.
#>

$ErrorActionPreference = 'Continue'
Set-StrictMode -Version 2

function Test-Administrator {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# Solicita UAC y vuelve a abrir este mismo fichero elevado.
if (-not (Test-Administrator)) {
    Write-Host 'Este script necesita permisos de Administrador. Solicitud de elevacion UAC...'
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"")
    try {
        Start-Process -FilePath 'powershell.exe' -ArgumentList $argList -Verb RunAs
    } catch {
        Write-Host 'No se concedieron permisos de Administrador. No se ejecutara el script.' -ForegroundColor Red
        Read-Host 'Pulsa ENTER para salir'
    }
    exit
}

function Pause-Menu { [void](Read-Host 'Pulsa ENTER para continuar') }
function Confirm-Action([string]$Message) {
    return ((Read-Host "$Message (s/n)").Trim().ToLowerInvariant() -eq 's')
}
function Set-RegDword([string]$Path, [string]$Name, [int]$Value) {
    if (-not (Test-Path $Path)) { New-Item -Path $Path -Force | Out-Null }
    New-ItemProperty -Path $Path -Name $Name -PropertyType DWord -Value $Value -Force | Out-Null
}
function Set-RegString([string]$Path, [string]$Name, [string]$Value) {
    if (-not (Test-Path $Path)) { New-Item -Path $Path -Force | Out-Null }
    New-ItemProperty -Path $Path -Name $Name -PropertyType String -Value $Value -Force | Out-Null
}
function Invoke-External([string]$File, [string]$Arguments = '') {
    Start-Process -FilePath $File -ArgumentList $Arguments -Wait
}
function Restart-Explorer {
    Get-Process explorer -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Process explorer.exe
}

function Show-Banner {
    Clear-Host
    Write-Host ' +----------------------------------------------+'
    Write-Host ' |             LIMPIA OPTIMIZA                  |'
    Write-Host ' |       WINDOWS 10/11 SCRIPT TWEAKER           |'
    Write-Host ' |          PowerShell de OptimiWin             |'
    Write-Host " |       $(Get-Date -Format 'dd/MM/yyyy')                        |"
    Write-Host ' +----------------------------------------------+'
    Write-Host ' Ejecutado con permisos de Administrador.'
}

function createGodMode {
    $desktop = [Environment]::GetFolderPath('Desktop')
    $folder = Join-Path $desktop 'GodMode.{ED7BA470-8E54-465E-825C-99712043E01C}'
    if (-not (Test-Path $folder)) {
        New-Item -ItemType Directory -Path $folder | Out-Null
        Write-Host 'Acceso directo Modo Dios creado en el escritorio.'
    } else { Write-Host 'El Modo Dios ya existe en el escritorio.' }
}
function disableUAC {
    Write-Host 'Se abrira la configuracion de Control de Cuentas de Usuario.'
    Start-Process UserAccountControlSettings.exe
}
function cleanSO {
    BorraTempFirefoxChrome    ' incluye  CarpetaWinSxS'
    Write-Host 'Se abrira Liberador de espacio en disco. Selecciona las opciones deseadas.'
    Start-Process cleanmgr.exe
}  
function noPWD {
    Start-Process control.exe -ArgumentList 'userpasswords2'
}
function optionalFeatures { Start-Process optionalfeatures.exe }
function showKeyboardTips {
    Start-Process 'https://support.microsoft.com/en-us/accessibility/windows/keyboard-shortcuts-in-windows?utm_source=chatgpt.com'
}
function disableSpyware {       <# Actualizado en Dic 2026 #>
    if (-not (Confirm-Action 'Se modificara la telemetria, servicios, tareas y el fichero HOSTS. Continuar?')) { return }
    Set-RegDword 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' 'AllowTelemetry' 0
    Set-RegDword 'HKLM:\SOFTWARE\Wow6432Node\Policies\Microsoft\Windows\DataCollection' 'AllowTelemetry' 0
    $log = Join-Path $env:ProgramData 'Microsoft\Diagnosis\ETLLogs\AutoLogger\AutoLogger-Diagtrack-Listener.etl'
    Remove-Item $log -Force -ErrorAction SilentlyContinue
    foreach ($svc in 'DiagTrack','RetailDemo','dmwappushservice') {
        Stop-Service $svc -Force -ErrorAction SilentlyContinue
        Set-Service $svc -StartupType Disabled -ErrorAction SilentlyContinue
    }
   $tasks = @(
      '\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser',
      '\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser Exp',
      '\Microsoft\Windows\Application Experience\ProgramDataUpdater',
      '\Microsoft\Windows\Application Experience\StartupAppTask',
      '\Microsoft\Windows\Application Experience\PcaPatchDbTask',
      '\Microsoft\Windows\Customer Experience Improvement Program\Consolidator',
      '\Microsoft\Windows\Customer Experience Improvement Program\KernelCeipTask',
      '\Microsoft\Windows\Customer Experience Improvement Program\Uploader',
      '\Microsoft\Windows\Customer Experience Improvement Program\UsbCeip',
      '\Microsoft\Windows\Customer Experience Improvement Program\BthSQM',
      '\Microsoft\Windows\Autochk\Proxy',
      '\Microsoft\Windows\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticDataCollector',
      '\Microsoft\Windows\DiskFootprint\Diagnostics',
      '\Microsoft\Windows\Diagnosis\Scheduled',
      '\Microsoft\Windows\Maintenance\WinSAT',
      '\Microsoft\Windows\PI\Sqm-Tasks',
      '\Microsoft\Windows\Windows Error Reporting\QueueReporting',
      '\Microsoft\Windows\CloudExperienceHost\CreateObjectTask',
      '\Microsoft\Windows\Device Information\Device',
      '\Microsoft\Windows\Device Information\Device User',
      '\Microsoft\Windows\Device Census\Device Census',
      '\Microsoft\Windows\Maps\MapsUpdateTask',
      '\Microsoft\Windows\Maps\MapsToastTask',
      '\Microsoft\Windows\Feedback\Siuf\DmClient',
      '\Microsoft\Windows\Feedback\Siuf\DmClientOnScenarioDownload',
      '\Microsoft\Windows\Power Efficiency Diagnostics\AnalyzeSystem',
      '\Microsoft\Windows\ApplicationData\appuriverifierdaily',
      '\Microsoft\Windows\ApplicationData\appuriverifierinstall',
      '\Microsoft\Windows\Speech\SpeechModelDownloadTask'
    )
    foreach ($task in $tasks) { & schtasks.exe /Change /TN $task /DISABLE 2>$null | Out-Null }
    # No  sobrescribe HOSTS. Esta version agrega los dominios sin destruir
    # entradas existentes ajenas a la lista.

    $hosts = Join-Path $env:SystemRoot 'System32\drivers\etc\hosts'          'Actualizado en Dic 2026'
    $domains = @('vortex.data.microsoft.com','vortex-win.data.microsoft.com','telecommand.telemetry.microsoft.com',
      'oca.telemetry.microsoft.com','sqm.telemetry.microsoft.com','watson.telemetry.microsoft.com',
      'redir.metaservices.microsoft.com','choice.microsoft.com','df.telemetry.microsoft.com',
      'reports.wes.df.telemetry.microsoft.com','wes.df.telemetry.microsoft.com','services.wes.df.telemetry.microsoft.com',
      'sqm.df.telemetry.microsoft.com','telemetry.microsoft.com','watson.ppe.telemetry.microsoft.com',
      'telemetry.appex.bing.net','telemetry.urs.microsoft.com','settings-sandbox.data.microsoft.com',
      'vortex-sandbox.data.microsoft.com','survey.watson.microsoft.com','watson.live.com','watson.microsoft.com',
      'statsfe2.ws.microsoft.com','compatexchange.cloudapp.net','diagnostics.support.microsoft.com',
      'corp.sts.microsoft.com','statsfe1.ws.microsoft.com','feedback.windows.com','feedback.search.microsoft.com',
      '65.55.108.23','65.39.117.230',
      '23.218.212.69','134.170.30.202','137.116.81.24','204.79.197.200',
      'v10.events.data.microsoft.com','v10c.events.data.microsoft.com',
      'v10.vortex-win.data.microsoft.com','self.events.data.microsoft.com',
      'functional.events.data.microsoft.com','browser.events.data.msn.com',
      'watson.events.data.microsoft.com','watsonc.events.data.microsoft.com',
      'umwatsonc.events.data.microsoft.com','*-umwatsonc.events.data.microsoft.com',
      'oca.microsoft.com','kmwatsonc.events.data.microsoft.com',
      '*-kmwatsonc.events.data.microsoft.com',
      'ceuswatcab01.blob.core.windows.net','ceuswatcab02.blob.core.windows.net',
      'eaus2watcab01.blob.core.windows.net','eaus2watcab02.blob.core.windows.net',
      'weus2watcab01.blob.core.windows.net','weus2watcab02.blob.core.windows.net')

    $existing = Get-Content $hosts -ErrorAction SilentlyContinue
    foreach ($domain in $domains) {
        if ($existing -notmatch [regex]::Escape($domain)) { Add-Content -Path $hosts -Value "0.0.0.0 $domain" }
    }
    Write-Host 'Configuracion de telemetria aplicada. Algunas politicas dependen de la version de Windows.'
}
function disableOneDrive {
    Set-RegDword 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive' 'DisableFileSyncNGSC' 1
    Set-RegDword 'HKLM:\SOFTWARE\Wow6432Node\Policies\Microsoft\Windows\OneDrive' 'DisableFileSyncNGSC' 1
    Write-Host 'Politica para deshabilitar la sincronizacion de OneDrive aplicada.'
}
function disableDefender {
    Write-Warning 'La desactivacion del antivirus reduce la seguridad. Las versiones actuales de Windows pueden ignorar esta politica.'
    if (-not (Confirm-Action 'Aplicar la politica heredada DisableAntiSpyware?')) { return }
    Set-RegDword 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender' 'DisableAntiSpyware' 1
    Set-RegDword 'HKLM:\SOFTWARE\Wow6432Node\Policies\Microsoft\Windows Defender' 'DisableAntiSpyware' 1
}
function showActivation {
    Start-Process cscript.exe -ArgumentList "//NoLogo `"$env:SystemRoot\System32\slmgr.vbs`" /dlv"
    Start-Process cscript.exe -ArgumentList "//NoLogo `"$env:SystemRoot\System32\slmgr.vbs`" /xpr"
}
function activate30 {
    if (-not (Confirm-Action 'Ejecutar el intento de activacion 30 veces?')) { return }
    1..30 | ForEach-Object {
        Write-Host "($_) Ejecutando slmgr.vbs /ato"
        Start-Process cscript.exe -ArgumentList "//NoLogo `"$env:SystemRoot\System32\slmgr.vbs`" /ato" -Wait
    }
}
function cleanApps {
    Write-Warning 'Esta operacion desinstala aplicaciones Appx y puede no ser reversible para todos los usuarios.'
    if (-not (Confirm-Action 'Continuar con la lista de aplicaciones del original?')) { return }
    $patterns = @('*Microsoft.Copilot*','*Bing*','*Zune*','*OneNote*','*3DBuilder*','*Getstarted*',
      '*Microsoft.People*','*MicrosoftOfficeHub*','*MicrosoftSolitaireCollection*','*WindowsAlarms*',
      '*WindowsMaps*','*WindowsPhone*','*windowscommunicationsapps*','*Microsoft.Appconnector*',
      '*Microsoft.Asphalt8Airborne*','*king.com.CandyCrushSodaSaga*','*Microsoft.DrawboardPDF*','*Facebook*',
      '*BethesdaSoftworks.FalloutShelter*','*FarmVille2CountryEscape*','*Microsoft.WindowsFeedbackHub*',
      '*Microsoft.GetHelp*','*Microsoft.Messaging*','*Wallet*','*ConnectivityStore*','*MinecraftUWP*',
      '*Microsoft.BingFinance*','*Microsoft.ZuneVideo*','*Netflix*','*Microsoft.BingNews*','*Microsoft.OneConnect*',
      '*PandoraMediaInc*','*CommsPhone*','*flaregamesGmbH.RoyalRevolt2*','*WindowsScan*','*AutodeskSketchBook*',
      '*bingsports*','*Microsoft.MicrosoftStickyNotes*','*Office.Sway*','*Twitter*','*Microsoft.BingWeather*',
      '*Microsoft.Xbox*','*Microsoft.YourPhone*')
    foreach ($pattern in $patterns) {
        Get-AppxPackage -AllUsers -Name $pattern -ErrorAction SilentlyContinue |
            ForEach-Object { Remove-AppxPackage -Package $_.PackageFullName -AllUsers -ErrorAction Continue }
    }
    Write-Host 'Se ha completado el intento de desinstalacion de aplicaciones.'
}
function powerSSD {
    Write-Warning 'El original desactiva VSS, busqueda, desfragmentacion programada, hibernacion y SysMain/Prefetch. Puede afectar a funciones del sistema.'
    if (-not (Confirm-Action 'Aplicar todas las modificaciones SSD del original?')) { return }
    & fsutil.exe behavior set disabledeletenotify 0
    & vssadmin.exe Delete Shadows /All /Quiet
    foreach ($svc in 'VSS','WSearch','SysMain') {
        Stop-Service $svc -Force -ErrorAction SilentlyContinue
        Set-Service $svc -StartupType Disabled -ErrorAction SilentlyContinue
    }
    & schtasks.exe /Change /TN '\Microsoft\Windows\Defrag\ScheduledDefrag' /DISABLE 2>$null
    & powercfg.exe -h off
    Set-RegDword 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters' 'EnablePrefetcher' 0
    Set-RegDword 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters' 'EnableSuperfetch' 0
    Set-RegDword 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' 'ClearPageFileAtShutdown' 0
    Set-RegDword 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' 'LargeSystemCache' 0
    Write-Host 'Se han aplicado los ajustes seleccionados.'
}
function disableScheduler {
    if (Confirm-Action 'Deshabilitar completamente el servicio Programador de tareas? Puede afectar tareas esenciales.') {
        Set-RegDword 'HKLM:\SYSTEM\CurrentControlSet\Services\Schedule' 'Start' 4
        Write-Warning 'Programador de tareas, debe reiniciar para detenerlo'
    }
}
function disableIPv6 {
    if (Confirm-Action 'Deshabilitar IPv6 en todos los adaptadores? Puede afectar conectividad y servicios.') {
        Get-NetAdapterBinding -ComponentID ms_tcpip6 -ErrorAction SilentlyContinue |
          Where-Object Enabled | Disable-NetAdapterBinding -ComponentID ms_tcpip6 -ErrorAction Continue
    }
}
function DisableWasteServices {
    if (-not (Confirm-Action 'Deshabilitar servicios innecesarios ?')) { return }
   # viejo $disabled = 'WSearch','SysMain','SSDPSRV','upnphost','RemoteRegistry','lfsvc','XboxGipSvc'

    $disabled = 'WSearch','SysMain','SSDPSRV','upnphost','RemoteRegistry','lfsvc','XboxGipSvc',
      'XblAuthManager','XblGameSave','XboxNetApiSvc','xbgm',
      'MapsBroker','RetailDemo','wisvc','WMPNetworkSvc',
      'PhoneSvc','Fax','WalletService','WiaRpc',
      'PcaSvc','WerSvc','wercplsupport',
      'lltdsvc','FDResPub','fdPHost',
        'WwanSvc','RmSvc',
      'SEMgrSvc','ScDeviceEnum',
      'SensorDataService','SensrSvc','SensorService',
      #'TabletInputService',
      'FrameServer','stisvc',
      'OneSyncSvc','PimIndexMaintenanceSvc',
      'UnistoreSvc','UserDataSvc',
      'CDPSvc','CDPUserSvc',
      'TrkWks','PhoneSvc',
      'AJRouter','ALG','NetTcpPortSharing',
      'PNRPsvc','p2psvc','p2pimsvc','PNRPAutoReg',
      'SNMPTRAP','WMPNetworkSvc'

    foreach ($svc in $disabled) {
        Stop-Service $svc -Force -ErrorAction SilentlyContinue
        Set-Service $svc -StartupType Disabled -ErrorAction SilentlyContinue
    }
    foreach ($svc in 'rasman','SessionEnv') { Set-Service $svc -StartupType Manual -ErrorAction SilentlyContinue }
    Set-RegDword 'HKLM:\SYSTEM\CurrentControlSet\Services\CDPSvc' 'Start' 4
    # CDPUserSvc puede tener sufijo por usuario; el valor se aplica como en el original.
    Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Services' -ErrorAction SilentlyContinue |
      Where-Object PSChildName -Like 'CDPUserSvc*' |
      ForEach-Object { Set-RegDword $_.PSPath 'Start' 4 }
}


function AnchoBanda_QoS {
    $path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Psched'
    $name = 'NonBestEffortLimit'
NonBestEffortLimit
    # Valor predeterminado
    $currentValue = 'No configurado'

    try {
        # Crear clave si no existe
        if (-not (Test-Path -LiteralPath $path)) {
            New-Item -Path $path -Force -ErrorAction Stop | Out-Null
        }

        # Consultar registro
        $regValue = Get-ItemPropertyValue `
            -LiteralPath $path `
            -Name $name `
            -ErrorAction SilentlyContinue

        if ($null -ne $regValue) {
            $currentValue = [string]$regValue
        }

        $prompt = ' Introduce el % de ancho de banda reservado (recomendado 8; actual: ' + $currentValue + ')'     # Solicitar nuevo valor
        $inputValue = Read-Host $prompt

        # Validar entrada
        if ($inputValue -notmatch '^(100|[0-9]{1,2})$') {
            Write-Warning 'Valor no valido; introduce un entero entre 0 y 100.'
            return
        }

        $newValue = [int]$inputValue

        # Escribir como REG_DWORD
        New-ItemProperty `
            -LiteralPath $path `
            -Name $name `
            -Value $newValue `
            -PropertyType DWord `
            -Force `
            -ErrorAction Stop | Out-Null

        Write-Host "NonBestEffortLimit configurado en $newValue %." -ForegroundColor Green
    }
    catch {
        Write-Host "Error al configurar QoS: $($_.Exception.Message)" -ForegroundColor Red
    }
}

function Subir_conexiones_TCP {
    Set-RegDword 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' 'EnableConnectionRateLimiting' 0
    Write-Host 'Configuracion TCP aplicada.'
}
function Quitar_Autoruns {
    if (-not (Confirm-Action 'Deshabilitar AutoRun para unidades y medios extraibles?')) { return }
    Set-RegDword 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'NoDriveTypeAutoRun' 255
    Set-RegDword 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'NoDriveAutoRun' 262143
    Set-RegDword 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'NoAutoRun' 1
    Set-RegDword 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'HonorAutoRunSetting' 1
    Set-RegDword 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'NoDriveTypeAutoRun' 255
    Set-RegDword 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'NoDriveAutoRun' 262143
    Set-RegDword 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'NoAutoRun' 1
    Set-RegDword 'HKLM:\SYSTEM\CurrentControlSet\Services\Cdrom' 'AutoRun' 0
    Set-RegString 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\IniFileMapping\Autorun.inf' '(Default)' '@SYS:DoesNotExist'
}
function BorraTempFirefoxChrome {
    if (-not (Confirm-Action 'Borrar cache de Chrome y Firefox y ejecutar limpieza WinSxS?')) { return }
    $chrome = Join-Path $env:LOCALAPPDATA 'Google\Chrome\User Data\Default\Cache\*'
    Remove-Item $chrome -Recurse -Force -ErrorAction SilentlyContinue
    $profiles = Join-Path $env:LOCALAPPDATA 'Mozilla\Firefox\Profiles'
    if (Test-Path $profiles) {
        Get-ChildItem $profiles -Directory -ErrorAction SilentlyContinue |
          ForEach-Object { Remove-Item (Join-Path $_.FullName 'cache2') -Recurse -Force -ErrorAction SilentlyContinue }
    }
    CarpetaWinSxS

}
function DisableWindowsUpdate {
    Write-Warning 'Deshabilitar Windows Update impide recibir actualizaciones de seguridad.'
    if (-not (Confirm-Action 'Deshabilitar servicios y tarea de Windows Update?')) { return }
    foreach ($svc in 'WaaSMedicSvc','wuauserv','UsoSvc') {
        Stop-Service $svc -Force -ErrorAction SilentlyContinue
    }
    # WaaSMedicSvc suele estar protegido; el cambio puede ser rechazado por Windows.
    Set-RegDword 'HKLM:\SYSTEM\CurrentControlSet\Services\WaaSMedicSvc' 'Start' 4
    Set-RegDword 'HKLM:\SYSTEM\CurrentControlSet\Services\wuauserv' 'Start' 3
    Set-RegDword 'HKLM:\SYSTEM\CurrentControlSet\Services\UsoSvc' 'Start' 4
    & schtasks.exe /Change /TN '\Microsoft\Windows\WindowsUpdate\Scheduled Start' /DISABLE
}
function DisableActivityHistory {
    $path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'
    Set-RegDword $path 'PublishUserActivities' 0
    Set-RegDword $path 'EnableActivityFeed' 0
    Set-RegDword $path 'UploadUserActivities' 0
    Set-RegDword 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' 'AllowTelemetry' 0
    Set-RegDword 'HKLM:\SOFTWARE\Wow6432Node\Policies\Microsoft\Windows\DataCollection' 'AllowTelemetry' 0
}
function CarpetaWinSxS {
    if (-not (Confirm-Action 'DISM limpiara componentes y Service Packs antiguos. Continuar?')) { return }
    & dism.exe /Online /Cleanup-Image /StartComponentCleanup
    & dism.exe /Online /Cleanup-Image /SPSuperseded
}
function MaintenanceScheduled {
    Set-RegDword 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Schedule\Maintenance' 'MaintenanceDisabled' 1
    Set-RegDword 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Schedule\Maintenance' 'WakeUp' 0
    Set-RegDword 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerSettings\238C9FA8-0AAD-41ED-83F4-97BE242C8F20\BD3B718A-0680-4D9D-8AB2-E1D2B4AC806D' 'Attributes' 0
    Write-Host 'Configuracion de mantenimiento y temporizadores aplicada.'
}
function TareasProgamadasEnciendenPC {
    Get-ScheduledTask | Where-Object { $_.Settings.WakeToRun -eq $true -and $_.State -ne 'Disabled' } |
      Format-Table TaskPath,TaskName,State -AutoSize
}
function Comp_Bitlocker {
    if (Get-Command Get-BitLockerVolume -ErrorAction SilentlyContinue) { Get-BitLockerVolume | Format-List * }
    else { & manage-bde.exe -status }
    Write-Host 'Comprueba VolumeStatus y ProtectionStatus.'
}
function MenuDerechoW11 {
    if (-not (Confirm-Action 'Restaurar el menu contextual clasico de Windows 11 y reiniciar Explorer?')) { return }
    $key = 'HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32'
    if (-not (Test-Path $key)) { New-Item $key -Force | Out-Null }
    Set-Item -Path $key -Value ''
    Restart-Explorer
}
function BorraTareaProgramadas {
    Write-Warning 'El script BORRA_TAREAS.ps1 externo puede eliminar o deshabilitar tareas del sistema.'
    & schtasks.exe /query /fo csv | Set-Content 'C:\TareasBackup.csv'
    Write-Host 'Copia de tareas guardada en C:\TareasBackup.csv'
    if (-not (Confirm-Action 'Descargar y ejecutar BORRA_TAREAS.ps1 desde el repositorio indicado en el original?')) { return }
    $url = 'https://raw.githubusercontent.com/JaviScriptsWin/Powershell/main/BORRA_TAREAS.ps1'
    $dest = Join-Path $PSScriptRoot 'BORRA_TAREAS.ps1'
    Invoke-WebRequest -Uri $url -OutFile $dest
    if (Confirm-Action 'Ultima confirmacion: ejecutar el script descargado?') {
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $dest
    }
}
function DesinstalaOffice {
    Write-Warning 'Se descargara y ejecutara un desinstalador externo de Office. Revisa el contenido antes de ejecutarlo.'
    if (-not (Confirm-Action 'Descargar UnninstallAllOffice.ps1?')) { return }
    $url = 'https://raw.githubusercontent.com/JaviScriptsWin/Powershell/main/UnninstallAllOffice.ps1'
    $dest = Join-Path $PSScriptRoot 'UnninstallAllOffice.ps1'
    Invoke-WebRequest -Uri $url -OutFile $dest
    if (Confirm-Action 'Ultimo aviso: ejecutar el desinstalador descargado?') {
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $dest
    }
}
function Disable_Recall {
    if (Confirm-Action 'Deshabilitar la caracteristica Recall mediante DISM?') {
        & dism.exe /online /disable-feature /featurename:Recall
        Write-Host 'Comando ejecutado. Reinicia para aplicar los cambios.'
    }
}
function Win11_Domains {
    Start-Process 'https://learn.microsoft.com/es-es/windows/privacy/windows-11-endpoints-non-enterprise-editions'
}
function DeleteChromeIA {
    Write-Warning 'Aplica politicas empresariales de Chrome para deshabilitar funciones de IA. No garantiza liberar 3-4 GB: el original no borra archivos.'
    if (-not (Confirm-Action 'Aplicar las politicas de Chrome del original?')) { return }
    $path = 'HKLM:\SOFTWARE\Policies\Google\Chrome'
    $values = @{
      AIModeSettings=1; GeminiSettings=1; HelpMeWriteSettings=2; CreateThemesSettings=2
      HistorySearchSettings=2; TabCompareSettings=2; AutofillPredictionSettings=2
      DevToolsGenAiSettings=2; SearchContentSharingSettings=1; TabOrganizerSettings=2
      GeminiActOnWebSettings=1; GenAILocalFoundationalModelSettings=1
    }
    foreach ($name in $values.Keys) { Set-RegDword $path $name $values[$name] }
}
function Fix_M2_Speed {
    $nvme = Get-CimInstance Win32_DiskDrive -Filter "InterfaceType='NVMe'" -ErrorAction SilentlyContinue
    if ($nvme | Where-Object Model -Match 'Samsung') {
        Write-Warning 'Se detecto un disco NVMe Samsung. El original recomienda NO aplicar las modificaciones.'
        return
    }
    if (-not $nvme) { Write-Warning 'No se ha detectado ningun disco NVMe. El original no especifica que hacer en este caso; no se modificara el registro.'; return }
    if (-not (Confirm-Action 'Aplicar las tres claves FeatureManagement para controlador NVMe nativo?')) { return }
    $path = 'HKLM:\SYSTEM\CurrentControlSet\Policies\Microsoft\FeatureManagement\Overrides'
    Set-RegDword $path '735209102' 1
    Set-RegDword $path '1853569164' 1
    Set-RegDword $path '156965516' 1
    Write-Host 'Claves aplicadas. Reinicia y comprueba el controlador en Administrador de dispositivos.'
}

function menuCortana {
    while ($true) {
        Clear-Host
        Write-Host '===== CORTANA ====='
        Write-Host '1 Deshabilitar Cortana'
        Write-Host '2 Habilitar Cortana'
        Write-Host '3 Desinstalar Cortana (descarga BAT externo)'
        Write-Host '4 Reinstalar/reparar (SFC /scannow)'
        Write-Host '5 Eliminar paquete Cortana de Windows 11'
        Write-Host '0 Volver'
        $op = Read-Host 'Opcion'
        switch ($op) {
            '1' {
                Set-RegDword 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search' 'AllowCortana' 0
                Set-RegDword 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Search' 'CortanaEnabled' 0
                Set-RegDword 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Search' 'SearchboxTaskbarMode' 0
                Set-RegDword 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Search' 'BingSearchEnabled' 0
                Restart-Explorer
            }
            '2' {
                Set-RegDword 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search' 'AllowCortana' 1
                Set-RegDword 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Search' 'CortanaEnabled' 1
                Set-RegDword 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Search' 'SearchboxTaskbarMode' 1
                Set-RegDword 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Search' 'BingSearchEnabled' 1
                Restart-Explorer
            }
            '3' {
                if (Confirm-Action 'La desinstalacion puede afectar a la busqueda del menu Inicio. Descargar y ejecutar BAT?') {
                    $dest = Join-Path $env:TEMP 'deleteCortana.bat'
                    Invoke-WebRequest 'https://raw.githubusercontent.com/aikoncwd/win10script/master/dependencias/deleteCortana.bat' -OutFile $dest
                    Start-Process $dest -Wait
                }
            }
            '4' { if (Confirm-Action 'Ejecutar sfc /scannow?') { Invoke-External 'sfc.exe' '/scannow' } }
            '5' {
                if (Confirm-Action 'Eliminar el paquete Cortana para todos los usuarios?') {
                    Get-AppxPackage -AllUsers '*Microsoft.549981C3F5F10*' | Remove-AppxPackage -AllUsers
                }
            }
            '0' { return }
            default { Write-Host 'Opcion no valida'; Start-Sleep 1 }
        }
        Pause-Menu
    }
}

$menu = @'
 1  = Habilitar icono en escritorio: Modo Dios
 2  = Deshabilitar Control de Cuentas de Usuario (UAC)
 3  = Ejecutar limpiador de Windows
 4  = Habilitar/Deshabilitar inicio de sesion sin password
 5  = Mostrar web con combinacion de teclas utiles
 6  = Instalar/Desinstalar caracteristicas de Windows
 7  = Impedir que Microsoft recopile informacion
 8  = Desinstalar Metro Apps pre-instaladas
 9  = Deshabilitar OneDrive
10  = Deshabilitar Windows Defender (politica heredada)
11  = Optimizar SSD (incluye comprobacion BitLocker, como el original)
12  = Mostrar estado de activacion de Windows
13  = Ejecutar slmgr /ato 30 veces
14  = Deshabilitar Programador de tareas
15  = Deshabilitar IPv6
16  = Deshabilitar servicios indicados en el original
17  = Reserva de Ancho de Banda
18  = Subir numero de conexiones TCP
19  = Eliminar todos los autoruns de Windows
20  = Menu Cortana
21  = Eliminar temporales Firefox/Chrome y limpiar WinSxS
22  = Deshabilitar Windows Update
23  = Deshabilitar historial de actividad
24  = Reducir carpeta WinSxS
25  = Deshabilitar mantenimiento programado
26  = Ver tareas programadas que pueden encender Windows
27  = Comprobar BitLocker
28  = Windows 11: menu contextual clasico
29  = Eliminar/deshabilitar tareas programadas (script externo)
30  = Desinstalar Office preinstalado (script externo)
31  = Deshabilitar Recall
32  = Ajustes de controlador NVMe M.2
33  = Optimizacion conjunta: 7, 8, 9, 11, 15, 16, 19
40  = Deshabilitar IA de Google Chrome
90  = Ver dominios de conexion de Windows 11
 0  = Salir
'@

$actions = @{
 '1'={createGodMode}; '2'={disableUAC}; '3'={cleanSO}; '4'={noPWD}; '5'={showKeyboardTips}
 '6'={optionalFeatures}; '7'={disableSpyware}; '8'={cleanApps}; '9'={disableOneDrive}
 '10'={disableDefender}; '11'={powerSSD; Comp_Bitlocker}; '12'={showActivation}
 '13'={activate30}; '14'={disableScheduler}; '15'={disableIPv6}; '16'={DisableWasteServices}
 '17'={AnchoBanda_QoS}; '18'={Subir_conexiones_TCP}; '19'={Quitar_Autoruns}
 '20'={menuCortana}; '21'={BorraTempFirefoxChrome}; '22'={DisableWindowsUpdate}
 '23'={DisableActivityHistory}; '24'={CarpetaWinSxS}; '25'={MaintenanceScheduled}
 '26'={TareasProgamadasEnciendenPC}; '27'={Comp_Bitlocker}; '28'={MenuDerechoW11}
 '29'={BorraTareaProgramadas}; '30'={DesinstalaOffice}; '31'={Disable_Recall}
 '32'={Fix_M2_Speed}
 '33'={disableSpyware; cleanApps; disableOneDrive; powerSSD; disableIPv6; DisableWasteServices; Quitar_Autoruns}
 '40'={DeleteChromeIA}; '90'={Win11_Domains}
}

#Show-Banner
while ($true) {
    Write-Host ' '
    Write-Host $menu
    $choice = (Read-Host 'Selecciona una opcion').Trim()
    if ($choice -eq '0') { Write-Host 'Gracias por utilizar OptiWin. Hasta pronto.'; break }
    if ($actions.ContainsKey($choice)) {
        Clear-Host
        try { & $actions[$choice] }
        catch { Write-Host "ERROR en la opcion ${choice}: $($_.Exception.Message)" -ForegroundColor Red }
        Write-Host ''
        Pause-Menu
        Clear-Host
    } else {
        Write-Host 'Opcion invalida. Introduce uno de los numeros del menu.' -ForegroundColor Yellow
        Start-Sleep -Seconds 3
        Clear-Host
    }
}
<# ver mas en O&O ShutUp10

The antispy tool for Windows 10 and 11!
https://www.oo-software.com/en/shutup10

#>
