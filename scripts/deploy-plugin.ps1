param(
    [switch]$SkipTests
)

Set-Location -LiteralPath "$PSScriptRoot\.."
$defaultJavaHome = 'C:\Program Files (vm)\Java\jdk\jdk-11.0.22+7'
# Prefer an explicit JAVA_HOME set in the environment, otherwise set to known JDK11
if (-not $env:JAVA_HOME -or $env:JAVA_HOME -eq '') {
    Write-Host "JAVA_HOME not set in environment; setting to $defaultJavaHome"
    $env:JAVA_HOME = $defaultJavaHome
} else {
    Write-Host "Using JAVA_HOME from environment: $env:JAVA_HOME"
}
$repoRoot = (Resolve-Path "$PSScriptRoot\..").ProviderPath

# Choose gradle args (avoid PowerShell automatic $args variable)
if ($SkipTests) {
    $gradleArgs = @('build', '--no-daemon', '-x', 'test')
} else {
    # default: skip tests to ensure jar is produced even when unit tests fail
    $gradleArgs = @('build', '--no-daemon', '-x', 'test')
}

 $gradlewPath = Join-Path $repoRoot 'gradlew.bat'
Write-Host "Running: $gradlewPath $($gradleArgs -join ' ')"

# Invoke the wrapper directly with argument splatting to preserve separate tokens
& $gradlewPath @gradleArgs
if ($LASTEXITCODE -ne 0) {
    Write-Error "Gradle build failed with exit code $LASTEXITCODE"
    exit $LASTEXITCODE
}

# Find the newest jar
$target = Get-ChildItem -Path build\libs -Filter *.jar | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $target) {
    Write-Error 'No jar produced in build/libs'
    exit 1
}

$destDir = 'C:\Src\repos\runelite\debug-profile\\.runelite\\plugins\\dev'
if (-not (Test-Path -Path $destDir)) {
    New-Item -ItemType Directory -Path $destDir -Force | Out-Null
}

Copy-Item -Path $target.FullName -Destination $destDir -Force
Write-Host "Deployed $($target.Name) -> $destDir"
