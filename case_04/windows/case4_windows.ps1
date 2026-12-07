<#
  Кейс-задача № 4. Автоматическая проверка, сборка, развёртывание в IIS и тестирование
  веб-приложения SchoolSkills.pro (Delphi WebBroker ISAPI + MS SQL Server).

  Запуск (PowerShell ОТ ИМЕНИ АДМИНИСТРАТОРА, из корня распакованного архива):
    powershell -ExecutionPolicy Bypass -File .\case_04\windows\case4_windows.ps1

  Отдельные этапы:  -Steps Check            (только проверка ПО, ничего не меняет)
                    -Steps Build,Db,Deploy,Test
  Если Delphi без компилятора командной строки (Community Edition) — соберите DLL в IDE
  (WINDOWS_STEPS.md, раздел 3) и укажите её:  -Steps Db,Deploy,Test -DllPath C:\...\SchoolSkillsWeb.dll

  Журнал: case_04\windows\case4_windows_log.txt — его содержимое и нужно прислать для отчёта.
  Скрипт не использует облачные сервисы; всё выполняется на localhost.
#>
param(
    [ValidateSet('Check','Build','Db','Deploy','Test','All')]
    [string[]]$Steps = @('All'),
    [string]$DllPath = '',
    [string]$SqlServer = '',
    [string]$SiteDir = 'C:\inetpub\SchoolSkills',
    [string]$PoolName = 'SchoolSkillsPool',
    [string]$AppName = 'SchoolSkills'
)

$ErrorActionPreference = 'Stop'
$Root     = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$Src      = Join-Path $Root 'case_04\delphi'
$SqlDir   = Join-Path $Root 'case_04\sql'
$BuildDir = Join-Path $Root 'case_04\build'
$LogFile  = Join-Path $PSScriptRoot 'case4_windows_log.txt'
$Url      = "http://localhost/$AppName/SchoolSkillsWeb.dll/"
$script:Results = New-Object System.Collections.ArrayList
if ($DllPath -and (Test-Path $DllPath)) { $DllPath = (Resolve-Path $DllPath).Path }

function Log([string]$m) { $line = "[{0:HH:mm:ss}] {1}" -f (Get-Date), $m; Write-Host $line; Add-Content -Path $LogFile -Value $line -Encoding UTF8 }
function Result([string]$id, [string]$name, [string]$status, [string]$detail = '') {
    [void]$script:Results.Add([pscustomobject]@{ ID = $id; Test = $name; Status = $status; Detail = $detail })
    Log ("{0,-7} {1,-6} {2} {3}" -f $id, $status, $name, $detail)
}
function Want([string]$s) { return ($Steps -contains 'All') -or ($Steps -contains $s) }

Set-Content -Path $LogFile -Value "Кейс 4 — журнал проверки на Windows, $(Get-Date -Format 'yyyy-MM-dd HH:mm')" -Encoding UTF8
Log "ОС: $((Get-CimInstance Win32_OperatingSystem).Caption) $([Environment]::OSVersion.Version); PowerShell $($PSVersionTable.PSVersion)"
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
Log "Права администратора: $isAdmin"

# ---------------------------------------------------------------- поиск ПО
$DelphiNames = @{ '19.0'='Delphi 10.2 Tokyo'; '20.0'='Delphi 10.3 Rio'; '21.0'='Delphi 10.4 Sydney';
                  '22.0'='Delphi 11 Alexandria'; '23.0'='Delphi 12 Athens'; '37.0'='Delphi 13 Florence' }
function Find-Delphi {
    $found = @()
    foreach ($k in 'HKLM:\SOFTWARE\WOW6432Node\Embarcadero\BDS', 'HKLM:\SOFTWARE\Embarcadero\BDS', 'HKCU:\Software\Embarcadero\BDS') {
        if (Test-Path $k) {
            foreach ($v in Get-ChildItem $k) {
                $rd = (Get-ItemProperty $v.PSPath -ErrorAction SilentlyContinue).RootDir
                if ($rd -and (Test-Path $rd)) { $found += [pscustomobject]@{ Ver = $v.PSChildName; Root = $rd.TrimEnd('\') } }
            }
        }
    }
    foreach ($d in Get-ChildItem 'C:\Program Files (x86)\Embarcadero\Studio\*' -Directory -ErrorAction SilentlyContinue) {
        $found += [pscustomobject]@{ Ver = $d.Name; Root = $d.FullName }
    }
    return $found | Sort-Object Root -Unique | Sort-Object { [double]($_.Ver -replace '[^\d.]','') } -Descending
}
function Find-SqlInstances {
    $k = 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\Instance Names\SQL'
    if (-not (Test-Path $k)) { return @() }
    return (Get-Item $k).Property
}
function SqlServerName([string]$inst) { if ($inst -eq 'MSSQLSERVER') { 'localhost' } else { "localhost\$inst" } }

$delphi = @(Find-Delphi)
$dcc = $null
if ($delphi.Count -eq 0) { Log 'Delphi: НЕ НАЙДЕН в реестре и в C:\Program Files (x86)\Embarcadero\Studio' }
foreach ($d in $delphi) {
    $name = $DelphiNames[$d.Ver]; if (-not $name) { $name = "BDS $($d.Ver)" }
    $c = Join-Path $d.Root 'bin\dcc32.exe'
    $bds = Join-Path $d.Root 'bin\bds.exe'
    $fv = ''; if (Test-Path $bds) { $fv = (Get-Item $bds).VersionInfo.FileVersion }
    Log ("Delphi: {0} ({1}), bds.exe {2}, dcc32.exe: {3}" -f $name, $d.Root, $fv, $(if (Test-Path $c) { $c } else { 'нет (вероятно, Community Edition)' }))
    if (-not $dcc -and (Test-Path $c)) { $dcc = $c; $script:DelphiRoot = $d.Root }
}

$instances = @(Find-SqlInstances)
if (-not $SqlServer) {
    if ($instances -contains 'SQLEXPRESS') { $SqlServer = SqlServerName 'SQLEXPRESS' }
    elseif ($instances.Count -gt 0) { $SqlServer = SqlServerName $instances[0] }
}
Log "SQL Server: экземпляры [$($instances -join ', ')]; используется: $(if ($SqlServer) { $SqlServer } else { 'НЕ НАЙДЕН' })"
$sqlcmd = (Get-Command sqlcmd.exe -ErrorAction SilentlyContinue).Source
Log "sqlcmd: $(if ($sqlcmd) { $sqlcmd } else { 'не найден (скрипты БД выполнить в SSMS)' })"

$provider = $null
foreach ($p in 'SQLOLEDB', 'MSOLEDBSQL19', 'MSOLEDBSQL') { if (Test-Path "Registry::HKEY_CLASSES_ROOT\$p\CLSID") { $provider = $p; break } }
Log "OLE DB-провайдер для ADO: $(if ($provider) { $provider } else { 'НЕ НАЙДЕН' })"

$iisFeatures = 'IIS-WebServerRole','IIS-WebServer','IIS-ISAPIExtensions','IIS-ManagementConsole','IIS-ManagementScriptingTools'
$missingIis = @()
foreach ($f in $iisFeatures) {
    $st = $null
    try { $st = (Get-WindowsOptionalFeature -Online -FeatureName $f -ErrorAction Stop).State } catch { }
    Log ("Компонент IIS {0}: {1}" -f $f, $(if ($st) { $st } else { 'не определён' }))
    if ("$st" -ne 'Enabled') { $missingIis += $f }
}

if (Want 'Check') {
    Result 'ENV-1' 'Delphi найден' $(if ($delphi.Count) { 'PASS' } else { 'FAIL' })
    Result 'ENV-2' 'Компилятор dcc32.exe' $(if ($dcc) { 'PASS' } else { 'BLOCKED' }) $(if ($dcc) { $dcc } else { 'собрать в IDE' })
    Result 'ENV-3' 'Экземпляр SQL Server' $(if ($SqlServer) { 'PASS' } else { 'FAIL' }) $SqlServer
    Result 'ENV-4' 'OLE DB-провайдер' $(if ($provider) { 'PASS' } else { 'FAIL' }) $provider
    Result 'ENV-5' 'Компоненты IIS (ISAPI)' $(if ($missingIis.Count -eq 0) { 'PASS' } else { 'FAIL' }) ($missingIis -join ',')
}

# ---------------------------------------------------------------- сборка
function Invoke-Dcc([string[]]$a, [string]$what) {
    Log "dcc32 $($a -join ' ')"
    $ErrorActionPreference = 'Continue'   # stderr внешней программы не должен прерывать скрипт
    $out = & $dcc @a 2>&1 | Out-String
    Add-Content -Path $LogFile -Value $out -Encoding UTF8
    if ($LASTEXITCODE -ne 0) { throw "Ошибка компиляции: $what (см. журнал)" }
}
function Get-PeMachine([string]$path) {
    $b = [IO.File]::ReadAllBytes($path); $pe = [BitConverter]::ToInt32($b, 0x3C)
    return '{0:X}' -f [BitConverter]::ToUInt16($b, $pe + 4)
}

if (Want 'Build') {
    if (-not $dcc) {
        Result 'BUILD-1' 'Сборка из командной строки' 'BLOCKED' 'нет dcc32.exe: собрать в IDE (WINDOWS_STEPS.md, раздел 3) и указать -DllPath'
    } else {
        try {
            New-Item -ItemType Directory -Force -Path "$BuildDir\dcu", "$BuildDir\test" | Out-Null
            $lib = Join-Path $script:DelphiRoot 'lib\win32\release'
            $ns  = '-NSSystem;Xml;Data;Datasnap;Web;Soap;Winapi;System.Win;Data.Win;Web.Win;Vcl'
            Push-Location $Src
            try {
                Invoke-Dcc @('-B', '-Q', $ns, "-U$lib", "-R$lib", "-E$BuildDir", "-NU$BuildDir\dcu", 'SchoolSkillsWeb.dpr') 'SchoolSkillsWeb.dpr'
            } finally { Pop-Location }
            $DllPath = Join-Path $BuildDir 'SchoolSkillsWeb.dll'
            $m = Get-PeMachine $DllPath
            Result 'BUILD-1' 'Компиляция SchoolSkillsWeb.dpr (dcc32)' 'PASS' $DllPath
            Result 'BUILD-2' 'DLL 32-битная (PE machine 14C)' $(if ($m -eq '14C') { 'PASS' } else { 'FAIL' }) "machine=$m"
            # модульный тест CourseView настоящим компилятором Delphi
            Invoke-Dcc @('-B', '-Q', '-CC', $ns, "-U$lib;$Src", "-R$lib", "-E$BuildDir\test", "-NU$BuildDir\dcu", (Join-Path $Root 'tests\test_courseview.dpr')) 'test_courseview.dpr'
            $ErrorActionPreference = 'Continue'
            $t = & (Join-Path $BuildDir 'test\test_courseview.exe') 2>&1 | Out-String
            Add-Content -Path $LogFile -Value $t -Encoding UTF8
            $code = $LASTEXITCODE; $ErrorActionPreference = 'Stop'
            Result 'BUILD-3' 'test_courseview.exe (7 проверок CourseView)' $(if ($code -eq 0) { 'PASS' } else { 'FAIL' }) "exit=$code"
        } catch { Result 'BUILD-1' 'Компиляция' 'FAIL' $_.Exception.Message }
    }
}
if (-not $DllPath) { $cand = Join-Path $BuildDir 'SchoolSkillsWeb.dll'; if (Test-Path $cand) { $DllPath = $cand } }

# ---------------------------------------------------------------- база данных
function Invoke-SqlFile([string]$file) {
    $ErrorActionPreference = 'Continue'
    $out = & $sqlcmd -S $SqlServer -E -C -b -f 65001 -i $file 2>&1 | Out-String
    Add-Content -Path $LogFile -Value $out -Encoding UTF8
    if ($LASTEXITCODE -ne 0) { throw "sqlcmd вернул $LASTEXITCODE для $file" }
}
if (Want 'Db') {
    if (-not $sqlcmd -or -not $SqlServer) {
        Result 'DB-1' 'Создание БД SchoolSkills' 'BLOCKED' 'нет sqlcmd/SQL Server: выполнить schoolskills_create.sql в SSMS'
    } else {
        try {
            Invoke-SqlFile (Join-Path $SqlDir 'schoolskills_create.sql')
            $ErrorActionPreference = 'Continue'
            $n = (& $sqlcmd -S $SqlServer -E -C -b -h -1 -W -Q 'SET NOCOUNT ON; SELECT COUNT(*) FROM SchoolSkills.dbo.Courses' 2>&1 | Out-String).Trim()
            $ErrorActionPreference = 'Stop'
            Result 'DB-1' 'schoolskills_create.sql выполнен, 3 курса' $(if ($n -eq '3') { 'PASS' } else { 'FAIL' }) "COUNT=$n"
        } catch { Result 'DB-1' 'Создание БД SchoolSkills' 'FAIL' $_.Exception.Message }
    }
}

# ---------------------------------------------------------------- IIS
if (Want 'Deploy') {
    try {
        if (-not $isAdmin) { throw 'Развёртывание требует запуска PowerShell от имени администратора' }
        if (-not $DllPath -or -not (Test-Path $DllPath)) { throw 'Нет SchoolSkillsWeb.dll: выполните Build или укажите -DllPath' }
        if ($missingIis.Count -gt 0) {
            Log "Включение компонентов IIS: $($missingIis -join ', ')"
            Enable-WindowsOptionalFeature -Online -FeatureName $missingIis -All -NoRestart | Out-Null
        }
        Import-Module WebAdministration
        New-Item -ItemType Directory -Force -Path $SiteDir | Out-Null
        if (Test-Path "IIS:\AppPools\$PoolName") { Stop-WebAppPool -Name $PoolName -ErrorAction SilentlyContinue; Start-Sleep 2 }
        Copy-Item $DllPath (Join-Path $SiteDir 'SchoolSkillsWeb.dll') -Force
        $ds = $SqlServer; if (-not $ds) { $ds = 'localhost\SQLEXPRESS' }
        $prov = $provider; if (-not $prov) { $prov = 'SQLOLEDB' }
        $extra = ''; if ($prov -like 'MSOLEDBSQL*') { $extra = 'Use Encryption for Data=Optional;' }
        $iniFile = Join-Path $SiteDir 'SchoolSkillsWeb.ini'
        if (Test-Path $iniFile) {
            Log "SchoolSkillsWeb.ini уже есть — рабочая настройка сохранена без изменений"
        } else {
            $ini = "[Database]`r`nConnectionString=Provider=$prov;Integrated Security=SSPI;Persist Security Info=False;${extra}Initial Catalog=SchoolSkills;Data Source=$ds`r`n[Log]`r`nErrorFile=C:\SchoolSkills\logs\error.txt`r`n"
            [IO.File]::WriteAllText($iniFile, $ini, (New-Object Text.UTF8Encoding $false))
            Log "SchoolSkillsWeb.ini создан: $($ini.Trim())"
        }

        if (-not (Test-Path "IIS:\AppPools\$PoolName")) { New-WebAppPool -Name $PoolName | Out-Null }
        Set-ItemProperty "IIS:\AppPools\$PoolName" -Name managedRuntimeVersion -Value ''
        Set-ItemProperty "IIS:\AppPools\$PoolName" -Name enable32BitAppOnWin64 -Value $true
        if (-not (Get-WebApplication -Site 'Default Web Site' -Name $AppName)) {
            New-WebApplication -Site 'Default Web Site' -Name $AppName -PhysicalPath $SiteDir -ApplicationPool $PoolName | Out-Null
        }
        $dllFull = Join-Path $SiteDir 'SchoolSkillsWeb.dll'
        $r = Get-WebConfiguration -PSPath 'MACHINE/WEBROOT/APPHOST' -Filter "system.webServer/security/isapiCgiRestriction/add[@path='$dllFull']"
        if (-not $r) {
            Add-WebConfiguration -PSPath 'MACHINE/WEBROOT/APPHOST' -Filter 'system.webServer/security/isapiCgiRestriction' -Value @{ path = $dllFull; allowed = 'True'; description = 'SchoolSkills' }
        } else {
            Set-WebConfigurationProperty -PSPath 'MACHINE/WEBROOT/APPHOST' -Filter "system.webServer/security/isapiCgiRestriction/add[@path='$dllFull']" -Name allowed -Value 'True'
        }
        Set-WebConfigurationProperty -PSPath 'MACHINE/WEBROOT/APPHOST' -Location "Default Web Site/$AppName" -Filter 'system.webServer/handlers' -Name accessPolicy -Value 'Read,Script,Execute'
        # страница ошибки приложения (код 500) не подменяется стандартной страницей IIS
        Set-WebConfigurationProperty -PSPath 'MACHINE/WEBROOT/APPHOST' -Location "Default Web Site/$AppName" -Filter 'system.webServer/httpErrors' -Name existingResponse -Value 'PassThrough'
        Start-WebAppPool -Name $PoolName -ErrorAction SilentlyContinue
        if ((Get-Website -Name 'Default Web Site').State -ne 'Started') { Start-Website -Name 'Default Web Site' }
        Result 'IIS-1' "Приложение /$AppName в пуле $PoolName (32-bit, без CLR)" 'PASS' $SiteDir

        if ($sqlcmd -and $SqlServer) {
            Invoke-SqlFile (Join-Path $SqlDir 'grant_iis_apppool.sql')
            Result 'IIS-2' "Вход IIS APPPOOL\$PoolName, только SELECT" 'PASS'
        } else { Result 'IIS-2' 'grant_iis_apppool.sql' 'BLOCKED' 'выполнить в SSMS' }
    } catch { Result 'IIS-1' 'Развёртывание в IIS' 'FAIL' $_.Exception.Message }
}

# ---------------------------------------------------------------- функциональные тесты
function Get-Page {
    $tempFile = [IO.Path]::GetTempFileName()
    try {
        $meta = & curl.exe --silent --show-error --max-time 60 --output $tempFile --write-out '%{http_code}|%{content_type}' $Url
        if ($LASTEXITCODE -ne 0) { throw "curl.exe failed: exit code $LASTEXITCODE" }
        $parts = ([string]$meta) -split '\|', 2
        if ($parts.Count -ne 2 -or $parts[0] -notmatch '^\d{3}$') { throw "Invalid HTTP metadata: $meta" }
        return [pscustomobject]@{ StatusCode = [int]$parts[0]; Content = [IO.File]::ReadAllText($tempFile, [Text.Encoding]::UTF8); Headers = @{ 'Content-Type' = $parts[1] } }
    } finally {
        Remove-Item -LiteralPath $tempFile -Force -ErrorAction SilentlyContinue
    }
}
if (Want 'Test') {
    try {
        $r = Get-Page
        $html = [string]$r.Content
        [IO.File]::WriteAllText((Join-Path $PSScriptRoot 'response_ok.html'), $html, (New-Object Text.UTF8Encoding $false))
        Result 'FT-1' "GET $Url -> 200" $(if ($r.StatusCode -eq 200) { 'PASS' } else { 'FAIL' }) "status=$($r.StatusCode)"
        $ct = [string]$r.Headers['Content-Type']
        Result 'FT-2' 'Content-Type text/html; charset=utf-8' $(if ($ct -match 'text/html' -and $ct -match 'utf-8') { 'PASS' } else { 'FAIL' }) $ct
        Result 'FT-3' 'Заголовки SchoolSkills.pro / Образовательные курсы' $(if ($html.Contains('<h1>SchoolSkills.pro</h1>') -and $html.Contains('Образовательные курсы')) { 'PASS' } else { 'FAIL' })
        $rows = ([regex]::Matches($html, '<tr>')).Count
        Result 'FT-4' 'Таблица: заголовок + 3 строки из БД' $(if ($rows -eq 4) { 'PASS' } else { 'FAIL' }) "tr=$rows"
        $titles = 'Основы программирования на Python', 'Подготовка к ОГЭ по математике', 'Русский язык: орфография и пунктуация'
        $pos = $titles | ForEach-Object { $html.IndexOf($_) }
        Result 'FT-5' 'Кириллица из БД отображается без искажений' $(if (($pos | Where-Object { $_ -lt 0 }).Count -eq 0) { 'PASS' } else { 'FAIL' })
        Result 'FT-6' 'Сортировка по названию (ORDER BY Title)' $(if ($pos[0] -lt $pos[1] -and $pos[1] -lt $pos[2] -and $pos[0] -ge 0) { 'PASS' } else { 'FAIL' })
    } catch { Result 'FT-1' "GET $Url" 'FAIL' $_.Exception.Message }

    # Ошибка подключения: временно указываем несуществующую БД (ini читается при каждом запросе)
    $iniPath = Join-Path $SiteDir 'SchoolSkillsWeb.ini'
    if (Test-Path $iniPath) {
        $orig = [IO.File]::ReadAllText($iniPath)
        try {
            [IO.File]::WriteAllText($iniPath, ($orig -replace 'Initial Catalog=SchoolSkills', 'Initial Catalog=SchoolSkills_NoSuchDb'), (New-Object Text.UTF8Encoding $false))
            $e = Get-Page
            $body = [string]$e.Content
            [IO.File]::WriteAllText((Join-Path $PSScriptRoot 'response_error.html'), $body, (New-Object Text.UTF8Encoding $false))
            Result 'FT-7' 'Нет доступа к БД -> код 500' $(if ($e.StatusCode -eq 500) { 'PASS' } else { 'FAIL' }) "status=$($e.StatusCode)"
            $ok = $body.Contains('Сервис временно недоступен') -and -not ($body -match 'Exception|OLE DB|SQLOLEDB|Login failed|SchoolSkills_NoSuchDb')
            Result 'FT-8' 'Страница ошибки без технических подробностей' $(if ($ok) { 'PASS' } else { 'FAIL' })
        } catch { Result 'FT-7' 'Проверка ошибки подключения' 'FAIL' $_.Exception.Message }
        finally { [IO.File]::WriteAllText($iniPath, $orig, (New-Object Text.UTF8Encoding $false)) }
        try { $r2 = Get-Page; Result 'FT-9' 'После восстановления настроек снова 200' $(if ($r2.StatusCode -eq 200) { 'PASS' } else { 'FAIL' }) }
        catch { Result 'FT-9' 'Повторный запрос' 'FAIL' $_.Exception.Message }
    } else { Result 'FT-7' 'Проверка ошибки подключения' 'NOT RUN' "нет $iniPath" }
}

Log ''
Log '==================== ИТОГ ===================='
$script:Results | Format-Table -AutoSize | Out-String -Width 200 | ForEach-Object { Log $_ }
$fail = @($script:Results | Where-Object { $_.Status -ne 'PASS' }).Count
Log $(if ($fail -eq 0) { 'Все выполненные проверки: PASS' } else { "Не PASS: $fail — см. строки выше" })
Log "Журнал: $LogFile"
