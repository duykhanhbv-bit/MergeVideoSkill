param(
  [string]$InputDir = (Get-Location).Path,
  [string]$Output,
  [ValidateSet('Name', 'LastWriteTime')]
  [string]$OrderBy = 'Name',
  [ValidateSet('Ask', 'Keep', 'Remove')]
  [string]$AudioMode = 'Ask',
  [string[]]$Extensions = @('.mp4', '.mov', '.mkv', '.avi', '.wmv', '.m4v', '.webm'),
  [string]$FfmpegPath,
  [string]$FfprobePath,
  [switch]$SkipProbe,
  [switch]$SkipVerify,
  [switch]$AllowMismatch,
  [switch]$IncludeExistingMerged
)

$ErrorActionPreference = 'Stop'
if ($PSVersionTable.PSVersion.Major -ge 7) {
  $PSNativeCommandUseErrorActionPreference = $false
}

function Invoke-NativeSafely {
  param([scriptblock]$Command)

  $previous = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  try {
    & $Command
    return $LASTEXITCODE
  } finally {
    $ErrorActionPreference = $previous
  }
}

function Resolve-Executable {
  param(
    [string]$Name,
    [string]$ExplicitPath,
    [string]$InputRoot,
    [string[]]$ToolRoots = @()
  )

  if ($ExplicitPath) {
    if (-not (Test-Path -LiteralPath $ExplicitPath)) {
      throw "$Name not found at explicit path: $ExplicitPath"
    }
    return (Resolve-Path -LiteralPath $ExplicitPath).Path
  }

  $cmd = Get-Command $Name -ErrorAction SilentlyContinue
  if ($cmd) {
    return $cmd.Source
  }

  foreach ($toolRoot in $ToolRoots) {
    if (-not $toolRoot) {
      continue
    }
    $npmPath = Join-Path $toolRoot "npm-ffmpeg\node_modules"
    $candidates = @(
      (Join-Path $npmPath "@ffmpeg-installer\win32-x64\ffmpeg.exe"),
      (Join-Path $npmPath "@ffprobe-installer\win32-x64\ffprobe.exe")
    )
    foreach ($candidate in $candidates) {
      if ((Split-Path -Leaf $candidate) -ieq "$Name.exe" -and (Test-Path -LiteralPath $candidate)) {
        return (Resolve-Path -LiteralPath $candidate).Path
      }
    }
  }

  $npm = Get-Command npm -ErrorAction SilentlyContinue
  if ($npm) {
    $installRoot = if ($ToolRoots.Count -gt 0 -and $ToolRoots[0]) { $ToolRoots[0] } else { Join-Path $InputRoot "_tools" }
    $prefix = Join-Path $installRoot "npm-ffmpeg"
    New-Item -ItemType Directory -Force -Path $prefix | Out-Null
    $npmExit = Invoke-NativeSafely { & $npm.Source install --prefix $prefix '@ffmpeg-installer/ffmpeg' '@ffprobe-installer/ffprobe' --no-audit --no-fund 2>&1 | ForEach-Object { Write-Host $_ } }
    if ($npmExit -ne 0) {
      throw "npm install for ffmpeg packages failed with exit code $npmExit"
    }
    return Resolve-Executable -Name $Name -InputRoot $InputRoot -ToolRoots $ToolRoots
  }

  throw "$Name was not found. Install ffmpeg or pass -${Name}Path explicitly."
}

function Convert-ToConcatPath {
  param([string]$Path)
  $normalized = $Path.Replace('\', '/').Replace("'", "'\''")
  return "file '$normalized'"
}

function Get-StreamSignature {
  param(
    [string]$Ffprobe,
    [string]$Path,
    [bool]$IncludeAudio = $true
  )

  $video = $null
  $videoExit = Invoke-NativeSafely { $script:NativeOutput = & $Ffprobe -v error -select_streams v:0 -show_entries stream=codec_name,width,height,pix_fmt,r_frame_rate -of csv=p=0:s=x $Path 2>$null }
  $video = $script:NativeOutput
  if ($videoExit -ne 0 -or -not $video) {
    throw "Could not read video stream: $Path"
  }
  $audio = 'removed'
  if ($IncludeAudio) {
    $audioExit = Invoke-NativeSafely { $script:NativeOutput = & $Ffprobe -v error -select_streams a:0 -show_entries stream=codec_name,sample_rate,channels -of csv=p=0:s=x $Path 2>$null }
    $audio = $script:NativeOutput
    if ($audioExit -ne 0) {
      throw "Could not read audio stream: $Path"
    }
    if (-not $audio) {
      throw "No audio stream found while AudioMode is Keep: $Path"
    }
  }
  $duration = $null
  $durationExit = Invoke-NativeSafely { $script:NativeOutput = & $Ffprobe -v error -show_entries format=duration -of default=nokey=1:noprint_wrappers=1 $Path 2>$null }
  $duration = $script:NativeOutput
  if ($durationExit -ne 0) {
    throw "Could not read duration: $Path"
  }

  [pscustomobject]@{
    Path = $Path
    Video = "$video"
    Audio = "$audio"
    Signature = if ($IncludeAudio) { "$video|$audio" } else { "$video" }
    Duration = [double]$duration
  }
}

function Format-Duration {
  param([double]$Seconds)
  $ts = [TimeSpan]::FromSeconds($Seconds)
  return ('{0:00}:{1:00}:{2:00}' -f [math]::Floor($ts.TotalHours), $ts.Minutes, $ts.Seconds)
}

function Resolve-AudioMode {
  param([string]$Mode)

  if ($Mode -ne 'Ask') {
    return $Mode
  }

  Write-Host "Chon che do am thanh:"
  Write-Host "1. Giu am thanh"
  Write-Host "2. Xoa am thanh"
  while ($true) {
    $choice = Read-Host "Nhap 1 hoac 2"
    switch ($choice.Trim()) {
      '1' { return 'Keep' }
      '2' { return 'Remove' }
      default { Write-Host "Lua chon khong hop le. Nhap 1 hoac 2." }
    }
  }
}

$root = (Resolve-Path -LiteralPath $InputDir).Path
$leaf = Split-Path -Leaf $root
$audioModeResolved = Resolve-AudioMode -Mode $AudioMode
if (-not $Output) {
  $suffix = if ($audioModeResolved -eq 'Remove') { 'merged_no-audio' } else { 'merged' }
  $Output = Join-Path $root "$leaf`_$suffix.mp4"
}
if (-not [System.IO.Path]::IsPathRooted($Output)) {
  $Output = Join-Path $root $Output
}
$Output = [System.IO.Path]::GetFullPath($Output)

$skillRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$packageRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\..\..')).Path
$toolRoots = @(
  (Join-Path $skillRoot '_tools'),
  (Join-Path $packageRoot '_tools'),
  (Join-Path $root '_tools')
)

$ffmpeg = Resolve-Executable -Name 'ffmpeg' -ExplicitPath $FfmpegPath -InputRoot $root -ToolRoots $toolRoots
$ffprobe = Resolve-Executable -Name 'ffprobe' -ExplicitPath $FfprobePath -InputRoot $root -ToolRoots $toolRoots

$extSet = @{}
foreach ($ext in $Extensions) {
  $key = if ($ext.StartsWith('.')) { $ext.ToLowerInvariant() } else { ".$($ext.ToLowerInvariant())" }
  $extSet[$key] = $true
}

$outputFull = $Output.ToLowerInvariant()
$videos = Get-ChildItem -LiteralPath $root -File |
  Where-Object {
    $extSet.ContainsKey($_.Extension.ToLowerInvariant()) -and
    $_.FullName.ToLowerInvariant() -ne $outputFull -and
    ($IncludeExistingMerged -or $_.BaseName -notmatch '(?i)(^|[_ -])merged($|[_ -])')
  }

if ($OrderBy -eq 'LastWriteTime') {
  $videos = $videos | Sort-Object LastWriteTime, Name
} else {
  $videos = $videos | Sort-Object Name
}

if (-not $videos -or $videos.Count -eq 0) {
  throw "No input videos found in $root"
}

$totalBytes = ($videos | Measure-Object Length -Sum).Sum
$drive = [System.IO.DriveInfo]::new([System.IO.Path]::GetPathRoot($Output))
if ($drive.AvailableFreeSpace -lt $totalBytes * 0.95) {
  Write-Warning ("Free space may be low. Inputs are {0:N2} GB, free space is {1:N2} GB." -f ($totalBytes / 1GB), ($drive.AvailableFreeSpace / 1GB))
}

Write-Host "Input folder: $root"
Write-Host "Input files : $($videos.Count)"
Write-Host "Order by    : $OrderBy"
Write-Host "Audio mode  : $audioModeResolved"
Write-Host "First file  : $($videos[0].Name)"
Write-Host "Last file   : $($videos[-1].Name)"
Write-Host "Output      : $Output"
Write-Host "ffmpeg      : $ffmpeg"
Write-Host "ffprobe     : $ffprobe"

$probeRows = @()
if (-not $SkipProbe) {
  Write-Host "Probing streams..."
  foreach ($v in $videos) {
    $probeRows += Get-StreamSignature -Ffprobe $ffprobe -Path $v.FullName -IncludeAudio ($audioModeResolved -eq 'Keep')
  }
  $groups = @($probeRows | Group-Object Signature)
  if ($groups.Count -gt 1) {
    $groups | Select-Object Count, Name | Format-Table -AutoSize
    if (-not $AllowMismatch) {
      throw "Input stream signatures differ. Re-run with -AllowMismatch only if stream-copy concat risk is acceptable."
    }
  }
  $durationSum = ($probeRows | Measure-Object Duration -Sum).Sum
  Write-Host ("Expected duration: {0} ({1:N2} hours)" -f (Format-Duration $durationSum), ($durationSum / 3600))
}

$concatList = Join-Path $root ("concat_list_{0}.txt" -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
$stdoutLog = Join-Path $root 'ffmpeg_concat_stdout.log'
$stderrLog = Join-Path $root 'ffmpeg_concat_stderr.log'
$lines = foreach ($v in $videos) { Convert-ToConcatPath -Path $v.FullName }
[System.IO.File]::WriteAllLines($concatList, $lines, [System.Text.UTF8Encoding]::new($false))

Write-Host "Concat list : $concatList"
Write-Host "Merging..."
$ffmpegArgs = @(
  '-hide_banner',
  '-y',
  '-f', 'concat',
  '-safe', '0',
  '-i', $concatList,
  '-map', '0:v:0'
)
if ($audioModeResolved -eq 'Keep') {
  $ffmpegArgs += @('-map', '0:a:0', '-c', 'copy')
} else {
  $ffmpegArgs += @('-an', '-c:v', 'copy')
}
$ffmpegArgs += @('-dn', '-sn', '-movflags', '+faststart', $Output)
$mergeExit = Invoke-NativeSafely { & $ffmpeg @ffmpegArgs 1> $stdoutLog 2> $stderrLog }
if ($mergeExit -ne 0) {
  Write-Host "--- ffmpeg stderr tail ---"
  Get-Content -LiteralPath $stderrLog -Tail 80 -ErrorAction SilentlyContinue
  throw "ffmpeg merge failed with exit code $mergeExit"
}

if (-not (Test-Path -LiteralPath $Output)) {
  throw "ffmpeg exited successfully but output was not created: $Output"
}

$outItem = Get-Item -LiteralPath $Output
$outDurationRaw = $null
$durationProbeExit = Invoke-NativeSafely { $script:NativeOutput = & $ffprobe -v error -show_entries format=duration -of default=nokey=1:noprint_wrappers=1 $Output 2>$null }
$outDurationRaw = $script:NativeOutput
if ($durationProbeExit -ne 0) {
  throw "Could not probe output duration: $Output"
}
$outDuration = [double]$outDurationRaw
$streamInfo = $null
$streamProbeExit = Invoke-NativeSafely { $script:NativeOutput = & $ffprobe -v error -show_entries stream=index,codec_type,codec_name,width,height,r_frame_rate,sample_rate,channels -of default=nokey=0:noprint_wrappers=0 $Output 2>$null }
$streamInfo = $script:NativeOutput
if ($streamProbeExit -ne 0) {
  throw "Could not probe output streams: $Output"
}
$audioProbeExit = Invoke-NativeSafely { $script:NativeOutput = & $ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 $Output 2>$null }
$outputAudioStreams = @($script:NativeOutput)
if ($audioProbeExit -ne 0) {
  throw "Could not probe output audio streams: $Output"
}
if ($audioModeResolved -eq 'Remove' -and $outputAudioStreams.Count -gt 0 -and $outputAudioStreams[0]) {
  throw "Output still contains audio streams even though AudioMode is Remove: $Output"
}

$verifyStatus = 'skipped'
if (-not $SkipVerify) {
  $verifyStatus = 'ok'
  $checkTimes = @(
    5,
    [math]::Max(5, [math]::Floor($outDuration / 2)),
    [math]::Max(5, [math]::Floor($outDuration - 15))
  ) | Select-Object -Unique
  foreach ($seconds in $checkTimes) {
    $stamp = Format-Duration $seconds
    $verifyExit = Invoke-NativeSafely { & $ffmpeg -v error -ss $stamp -i $Output -frames:v 1 -f null - 2>&1 | ForEach-Object { Write-Host "[$stamp] $_" } }
    if ($verifyExit -ne 0) {
      $verifyStatus = "failed at $stamp"
      break
    }
  }
}

Write-Host ""
Write-Host "Completed."
[pscustomobject]@{
  Output = $Output
  InputFiles = $videos.Count
  OrderBy = $OrderBy
  AudioMode = $audioModeResolved
  SizeGB = [math]::Round($outItem.Length / 1GB, 2)
  Duration = Format-Duration $outDuration
  Verify = $verifyStatus
  ConcatList = $concatList
  StdoutLog = $stdoutLog
  StderrLog = $stderrLog
  Streams = ($streamInfo -join "`n")
} | Format-List
