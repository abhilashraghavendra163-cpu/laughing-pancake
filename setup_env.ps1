# PowerShell script to setup local development environment for Flutter & Android
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue" # Disables progress bar rendering, accelerating WebRequests by up to 10x-20x

$srcDir = "C:\Users\ABHILASH\src"
if (-not (Test-Path $srcDir)) {
    New-Item -ItemType Directory -Path $srcDir | Out-Null
    Write-Host "Created source directory: $srcDir"
}

# 1. Download OpenJDK 17
$jdkUrl = "https://github.com/adoptium/temurin17-binaries/releases/download/jdk-17.0.11%2B9/OpenJDK17U-jdk_x64_windows_hotspot_17.0.11_9.zip"
$jdkZip = Join-Path $srcDir "openjdk.zip"
$jdkDest = Join-Path $srcDir "jdk"

if (-not (Test-Path $jdkDest)) {
    Write-Host "Downloading OpenJDK 17..."
    Invoke-WebRequest -Uri $jdkUrl -OutFile $jdkZip
    Write-Host "Extracting OpenJDK 17..."
    Expand-Archive -Path $jdkZip -DestinationPath $srcDir
    
    # Rename the extracted folder (e.g. jdk-17.0.11+9) to jdk
    $extractedFolder = Get-ChildItem $srcDir -Directory -Filter "jdk-17*" | Select-Object -First 1
    if ($extractedFolder) {
        Rename-Item -Path $extractedFolder.FullName -NewName "jdk"
    }
    Remove-Item $jdkZip
    Write-Host "OpenJDK 17 set up at $jdkDest"
} else {
    Write-Host "OpenJDK 17 already exists."
}

# 2. Download Flutter SDK
$flutterUrl = "https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.22.2-stable.zip"
$flutterZip = Join-Path $srcDir "flutter.zip"
$flutterDest = Join-Path $srcDir "flutter"

if (-not (Test-Path $flutterDest)) {
    # Clean up any partial download
    if (Test-Path $flutterZip) {
        Remove-Item $flutterZip -Force
        Write-Host "Cleaned up partial flutter.zip file."
    }
    
    Write-Host "Downloading Flutter SDK (silently, at full speed)..."
    Invoke-WebRequest -Uri $flutterUrl -OutFile $flutterZip
    Write-Host "Extracting Flutter SDK..."
    Expand-Archive -Path $flutterZip -DestinationPath $srcDir
    Remove-Item $flutterZip
    Write-Host "Flutter SDK set up at $flutterDest"
} else {
    Write-Host "Flutter SDK already exists."
}

# 3. Download Android SDK Command-Line Tools
$cmdToolsUrl = "https://dl.google.com/android/repository/commandlinetools-win-11076708_latest.zip"
$cmdToolsZip = Join-Path $srcDir "cmdline-tools.zip"
$androidSdkDir = Join-Path $srcDir "android-sdk"
$cmdToolsDest = Join-Path $androidSdkDir "cmdline-tools"

if (-not (Test-Path $cmdToolsDest)) {
    Write-Host "Downloading Android SDK Command-Line Tools..."
    New-Item -ItemType Directory -Path $cmdToolsDest -Force | Out-Null
    Invoke-WebRequest -Uri $cmdToolsUrl -OutFile $cmdToolsZip
    Write-Host "Extracting Command-Line Tools..."
    Expand-Archive -Path $cmdToolsZip -DestinationPath (Join-Path $srcDir "temp-cmdline")
    
    # Structure must be: android-sdk/cmdline-tools/latest/bin
    New-Item -ItemType Directory -Path (Join-Path $cmdToolsDest "latest") -Force | Out-Null
    Copy-Item -Path (Join-Path $srcDir "temp-cmdline\cmdline-tools\*") -Destination (Join-Path $cmdToolsDest "latest") -Recurse -Force
    Remove-Item (Join-Path $srcDir "temp-cmdline") -Recurse -Force
    Remove-Item $cmdToolsZip
    Write-Host "Android Command-Line Tools set up."
} else {
    Write-Host "Android Command-Line Tools already exists."
}

# Set Environment Variables for the script execution context
$env:JAVA_HOME = $jdkDest
$env:ANDROID_HOME = $androidSdkDir
$env:PATH = "$flutterDest\bin;$jdkDest\bin;$androidSdkDir\cmdline-tools\latest\bin;$androidSdkDir\platform-tools;$env:PATH"

# 4. Install Android SDK components (platforms, build-tools, platform-tools)
Write-Host "Installing Android SDK platforms and build tools..."
# Create an empty repositories.cfg to avoid warning
$homeDir = [System.Environment]::GetFolderPath("UserProfile")
$sdkDir = Join-Path $homeDir ".android"
if (-not (Test-Path $sdkDir)) { New-Item -ItemType Directory -Path $sdkDir | Out-Null }
New-Item -ItemType File -Path (Join-Path $sdkDir "repositories.cfg") -Force | Out-Null

# Install tools
& sdkmanager.bat "platform-tools" "platforms;android-34" "build-tools;34.0.0" --sdk_root=$androidSdkDir

# 5. Accept SDK licenses
Write-Host "Accepting Android SDK licenses..."
$licenseFile = Join-Path $androidSdkDir "licenses\android-sdk-license"
if (-not (Test-Path $licenseFile)) {
    # Pipe 'y' to sdkmanager --licenses
    $process = Start-Process -FilePath "sdkmanager.bat" -ArgumentList "--licenses --sdk_root=$androidSdkDir" -RedirectStandardInput "C:\Users\ABHILASH\OneDrive\Desktop\appp\yes.txt" -NoNewWindow -PassThru -Wait
}

# Verify configuration
Write-Host "Verifying configuration with flutter doctor..."
flutter config --android-sdk $androidSdkDir
flutter config --jdk-dir $jdkDest
flutter doctor -v

Write-Host "Environment Setup Complete!"
