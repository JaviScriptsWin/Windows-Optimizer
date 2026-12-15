REM < This script specifically stop Windows 1x services and processes that are unnecessary but consume Power, CPU and RAM resources.For example: new IA function, Index Service, Telemetry,  ...
REM < You can download from CMD command line running and then execute the batch file STOPServices24.cmd
REM < Or  copy and paste the next command line.
REM You can Download and Run last version   typping on CMD the command: " curl -LJO https://raw.githubusercontent.com/JaviScriptsWin/Windows-Optimizer/main/STOPServices25.cmd && stopservices25.cmd "

@echo off
REM ---- Nov 2026 
sc stop whesvc
sc stop WSAIFabricSvc
sc config whesvc start=disabled
sc config WSAIFabricSvc start=disabled
@echo off
title Optimizador de Servicios Windows 11 - Diciembre 2026
color 0A

REM ============================================================================
REM 1. NUEVOS SERVICIOS INNECESARIOS (IA, TELEFONIA, WIDGETS Y TELEMETRIA 2026)
REM ============================================================================

REM --- Inteligencia Artificial (Copilot, Recall y AI Fabric) ---
sc stop WSAIFabricSvc                      >nul 2>&1
sc config WSAIFabricSvc start=disabled     >nul 2>&1
sc stop AarSvc                             >nul 2>&1
taskkill /f /im Copilot.exe                 >nul 2>&1
taskkill /f /im AIHost.exe                 >nul 2>&1

REM --- Telefonia y Sincronizacion Movil (Cross-Device / Enlace Movil) ---
sc stop PhoneSvc >nul 2>&1
sc config PhoneSvc start=disabled >nul 2>&1
sc stop IpOverUsbSvc >nul 2>&1
sc config IpOverUsbSvc start=disabled >nul 2>&1
taskkill /f /im CrossDeviceResume.exe >nul 2>&1
taskkill /f /im PhoneExperienceHost.exe >nul 2>&1

REM --- Widgets y Panel de Noticias ---
taskkill /f /im Widgets.exe >nul 2>&1
taskkill /f /im WidgetService.exe >nul 2>&1
reg add "HKLM\SOFTWARE\Policies\Microsoft\Dsh" /v AllowNewsAndInterests /t REG_DWORD /d 0 /f >nul 2>&1

REM --- Telemetria, Salud del Sistema e Informes ---
sc stop DiagTrack >nul 2>&1
sc config DiagTrack start=disabled >nul 2>&1
sc stop whesvc >nul 2>&1
sc config whesvc start=disabled >nul 2>&1
sc stop WerSvc >nul 2>&1
sc config WerSvc start=disabled >nul 2>&1
sc stop wisvc >nul 2>&1
sc config wisvc start=disabled >nul 2>&1
sc stop dmwappushservice >nul 2>&1
sc config dmwappushservice start=disabled >nul 2>&1

REM --- Funciones domesticas innecesarias (Mapas, Pagos NFC, Demo, Control Parental) ---
sc stop MapsBroker >nul 2>&1
sc config MapsBroker start=disabled >nul 2>&1
sc stop SEMgrSvc >nul 2>&1
sc config SEMgrSvc start=disabled >nul 2>&1
sc stop RetailDemo >nul 2>&1
sc config RetailDemo start=disabled >nul 2>&1
sc stop WpcMonSvc >nul 2>&1
sc config WpcMonSvc start=disabled >nul 2>&1
sc stop lfsvc >nul 2>&1
sc config lfsvc start=disabled >nul 2>&1

REM ============================================================================
REM 2. RENDIMIENTO, INDEXACION Y SERVICIOS POR USUARIO (COMODINES SEGUROS)
REM ============================================================================

REM --- SysMain (Superfetch - innecesario en discos SSD/NVMe) ---
sc stop SysMain >nul 2>&1
sc config SysMain start=disabled >nul 2>&1

REM --- Windows Search (Comentar con REM si usas mucho la busqueda de archivos) ---
sc stop WSearch >nul 2>&1
sc config WSearch start=disabled >nul 2>&1

REM --- Servicios por sesion de usuario (usa powershell para evitar sufijos aleatorios) ---
powershell -Command "Get-Service PimIndexMaintenanceSvc*, UserDataSvc*, UdkUserSvc*, UnistoreSvc*, OneSyncSvc* | Stop-Service -Force -ErrorAction SilentlyContinue" >nul 2>&1
sc config OneSyncSvc start=disabled >nul 2>&1

REM ============================================================================
REM 3. VIRTUALIZACION (HYPER-V) Y REDES AVANZADAS
REM ============================================================================
REM Nota: No ejecutar si usas WSL2, Docker Desktop o maquinas virtuales Hyper-V
for %%s in (vmms hvhost vmickvpexchange vmicheartbeat vmicrdv vmictimesync vmicshutdown vmicvmsession vmicvss vmicguestinterface UevAgentService hns nvagent) do (
    sc stop %%s >nul 2>&1
)

REM --- Redes heredadas (NetBIOS y Acceso Remoto) ---
sc stop lmhosts >nul 2>&1
sc stop PolicyAgent >nul 2>&1
sc stop RasMan >nul 2>&1
sc stop RmSvc >nul 2>&1
sc stop DusmSvc >nul 2>&1

REM ============================================================================
REM 4. HARDWARE ESPECIFICO (BIOMETRIA, TACTIL E IMPRESION)
REM ============================================================================

REM --- Biometria (Huella/Windows Hello) y Pantalla Tactil ---
sc stop WbioSrvc >nul 2>&1
sc stop TabletInputService >nul 2>&1
REM Nota: No detener TextInputManagementService ni ctfmon.exe en Win11 o fallara el teclado en buscador

REM --- Cola de Impresion (Descomentar solo si NUNCA imprimes ni generas PDF) ---
REM sc stop spooler >nul 2>&1

REM ============================================================================
REM 5. WINDOWS UPDATE (DETENCION TEMPORAL DE PROCESOS EN SEGUNDO PLANO)
REM ============================================================================
REM Se detienen para liberar RAM/CPU ahora, pero se dejan en Manual para no romper actualizaciones
for %%u in (wuauserv UsoSvc WaaSMedicSvc DoSvc uhssvc) do (
    sc stop %%u >nul 2>&1
)
taskkill /f /im MoUsoCoreWorker.exe >nul 2>&1
taskkill /f /im TiWorker.exe >nul 2>&1

REM ============================================================================
REM 6. APLICACIONES DE TERCEROS Y BLOATWARE MICROSOFT
REM ============================================================================

REM --- Xbox y Game Bar (Detener si no juegas o no usas Game Pass) ---
sc stop XblAuthManager >nul 2>&1
sc config XblAuthManager start=demand >nul 2>&1
sc stop XblGameSave >nul 2>&1
sc config XblGameSave start=demand >nul 2>&1
sc stop XboxNetApiSvc                         >nul 2>&1
sc config XboxNetApiSvc start=demand         >nul 2>&1
taskkill /f /im GameBar.exe                 >nul 2>&1
taskkill /f /im GameBarFTServer.exe         >nul 2>&1

REM --- Microsoft Edge (Procesos residentes y actualizadores) ---
sc stop edgeupdate >nul 2>&1
sc config edgeupdate start=demand             >nul 2>&1
sc stop MicrosoftEdgeElevationService         >nul 2>&1
sc config MicrosoftEdgeElevationService start=demand >nul 2>&1
taskkill /f /im msedge.exe                     >nul 2>&1
taskkill /f /im MicrosoftEdgeUpdate.exe         >nul 2>&1

REM --- Microsoft Office Click-to-Run ---
sc stop ClickToRunSvc                         >nul 2>&1
sc config ClickToRunSvc start=demand             >nul 2>&1
taskkill /f /im OfficeClickToRun.exe             >nul 2>&1
taskkill /f /im MSOSYNC.EXE                 >nul 2>&1

REM --- Adobe Reader / Acrobat ---
for %%a in (AdobeARMservice AGMService AGSService) do (
    sc stop %%a >nul 2>&1
    sc config %%a start=demand >nul 2>&1
)
taskkill /f /im armsvc.exe >nul 2>&1
taskkill /f /im AdobeCollabSync.exe >nul 2>&1

REM --- Google Update y Crash Handlers ---
taskkill /f /im GoogleUpdate.exe >nul 2>&1
taskkill /f /im GoogleCrashHandler.exe >nul 2>&1
taskkill /f /im GoogleCrashHandler64.exe >nul 2>&1

REM --- OpenVPN (Solo detener si no estas conectado) ---
sc stop OpenVPNService >nul 2>&1
sc stop OpenVPNServiceInteractive >nul 2>&1

REM --- Procesos UWP residuales en segundo plano ---
taskkill /f /im Microsoft.Photos.exe 	>nul 2>&1
taskkill /f /im HelpPane.exe 			>nul 2>&1
taskkill /f /im UserOOBEBroker.exe 		>nul 2>&1
taskkill /f /im SgrmBroker.exe 			>nul 2>&1

echo ============================================================================
echo  Optimizacion completada. Servicios innecesarios detenidos y configurados.
echo  Si algo que necesitas ha dejado de funcionar, reinicia Windows. 
echo ============================================================================
pause
sc stop MySQL80
sc stop wercplsupport

REM ++++++++++++++More and better: +++++++++++++++++++++++++++++++++++++
REM https://christitus.com/debloat-windows-10/
REM https://gist.github.com/Brandonbr1/e93fc0219ba68fa0ed37a5f1e4717c1d
REM https://superuser.com/questions/1609004/windows-10-which-services-and-windows-features-and-so-on-are-unnecesary-and-ca
REM Para Activity History Permanently 
REM https://www.majorgeeks.com/content/page/how_to_disable_windows_10_activity_history_permanently.html
REM How to Disable All Advertising and Sponsored Apps in Windows 10 
REM https://www.majorgeeks.com/content/page/how_to_disable_all_advertising_and_sponsored_apps_in_windows_10.html
REM >>>>> TELEMETRIA Y DEMAS : https://pcseguro.es/preguntenos/como-deshabilitar-microsoft-compatibility-telemetry-compattelrunner-exe/
REM Servicios W10 & W11  a deshabilitar   https://gist.github.com/Aldaviva/0eb62993639da319dc456cc01efa3fe5
pause

 

