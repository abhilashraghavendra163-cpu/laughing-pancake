# PowerShell script to patch Android build configurations
$ErrorActionPreference = "Stop"

$manifestPath = "android/app/src/main/AndroidManifest.xml"
$gradlePath = "android/app/build.gradle"

if (Test-Path $manifestPath) {
    Write-Host "Patching AndroidManifest.xml..."
    $content = Get-Content $manifestPath -Raw
    
    $permissions = @(
        '    <uses-permission android:name="android.permission.USE_BIOMETRIC"/>',
        '    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>',
        '    <uses-permission android:name="android.permission.VIBRATE"/>',
        '    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>',
        '    <uses-permission android:name="android.permission.CAMERA"/>'
    )

    foreach ($perm in $permissions) {
        if ($perm -match 'android\.permission\.[A-Z_]+') {
            $permName = $Matches[0]
            if (-not ($content -match [regex]::Escape($permName))) {
                $content = $content -replace '(<manifest[^>]*>)', "`$1`n$perm"
                Write-Host "Added $permName permission to AndroidManifest.xml"
            } else {
                Write-Host "$permName permission already present."
            }
        }
    }
    Set-Content $manifestPath $content
} else {
    Write-Warning "AndroidManifest.xml not found yet."
}

if (Test-Path $gradlePath) {
    Write-Host "Patching build.gradle..."
    $content = Get-Content $gradlePath -Raw
    
    # Replace minSdkVersion with 23
    if ($content -match "minSdkVersion") {
        # Replace minSdkVersion flutter.minSdkVersion with minSdkVersion 23
        $content = $content -replace "minSdkVersion\s+flutter.minSdkVersion", "minSdkVersion 23"
        # Or replace minSdkVersion 21
        $content = $content -replace "minSdkVersion\s+21", "minSdkVersion 23"
        $content = $content -replace "minSdkVersion\s+19", "minSdkVersion 23"
        
        Set-Content $gradlePath $content
        Write-Host "minSdkVersion set to 23 in build.gradle"
    } else {
        Write-Host "minSdkVersion field not found in build.gradle"
    }
} else {
    Write-Warning "build.gradle not found yet."
}

Write-Host "Android Build configurations patched successfully!"
