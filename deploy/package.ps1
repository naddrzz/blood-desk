# Embeds the manifest and the icon into a freshly built BloodDesk.exe.
# Blood's Windows linker flags do not accept resource files, so this runs after `blood build`.
param([Parameter(Mandatory)][string]$Built, [Parameter(Mandatory)][string]$Output)
$ErrorActionPreference = 'Stop'

$mt = Get-Command mt.exe -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Source
if (-not $mt) {
    $mt = Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\bin\*\x64\mt.exe" | Sort-Object FullName | Select-Object -Last 1 -ExpandProperty FullName
}
if (-not $mt) { throw 'mt.exe not found. Install the Windows SDK.' }

Add-Type -Namespace Native -Name Resource -MemberDefinition @'
[DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)] public static extern IntPtr BeginUpdateResource(string file, bool delete);
[DllImport("kernel32.dll", SetLastError=true)] public static extern bool UpdateResource(IntPtr update, IntPtr type, IntPtr name, ushort language, byte[] data, int size);
[DllImport("kernel32.dll", SetLastError=true)] public static extern bool EndUpdateResource(IntPtr update, bool discard);
'@
function Assert-Win32([bool]$ok, [string]$what) {
    if (-not $ok) { throw "$what failed: $([Runtime.InteropServices.Marshal]::GetLastWin32Error())" }
}

# Work on a copy: antivirus often still holds the file the linker has just written.
$work = Join-Path ([IO.Path]::GetTempPath()) "blood-desk-$PID.exe"
Copy-Item -Force $Built $work
try {
    & $mt -nologo -manifest "$PSScriptRoot\controls.manifest" "-inputresource:$work;#1" "-outputresource:$work;#1"
    if ($LASTEXITCODE -ne 0) { throw "mt.exe failed: $LASTEXITCODE" }

    # An .ico directory entry is 16 bytes and ends in a file offset. RT_GROUP_ICON (14) wants a
    # 14-byte entry that ends in the ID of an RT_ICON (3) resource.
    $ico = [IO.File]::ReadAllBytes("$PSScriptRoot\blood-desk.ico")
    $count = [BitConverter]::ToUInt16($ico, 4)
    $group = New-Object IO.MemoryStream
    $group.Write($ico, 0, 6)
    $update = [Native.Resource]::BeginUpdateResource($work, $false)
    Assert-Win32 ($update -ne [IntPtr]::Zero) 'BeginUpdateResource'
    for ($i = 0; $i -lt $count; $i++) {
        $entry = 6 + 16 * $i
        $size = [BitConverter]::ToInt32($ico, $entry + 8)
        $image = New-Object byte[] $size
        [Array]::Copy($ico, [BitConverter]::ToInt32($ico, $entry + 12), $image, 0, $size)
        Assert-Win32 ([Native.Resource]::UpdateResource($update, [IntPtr]3, [IntPtr]($i + 1), 0, $image, $size)) 'UpdateResource'
        $group.Write($ico, $entry, 12)
        $group.Write([BitConverter]::GetBytes([uint16]($i + 1)), 0, 2)
    }
    Assert-Win32 ([Native.Resource]::UpdateResource($update, [IntPtr]14, [IntPtr]1, 0, $group.ToArray(), [int]$group.Length)) 'UpdateResource'
    Assert-Win32 ([Native.Resource]::EndUpdateResource($update, $false)) 'EndUpdateResource'
    Copy-Item -Force $work $Output
} finally {
    Remove-Item -Force $work -ErrorAction SilentlyContinue
}
