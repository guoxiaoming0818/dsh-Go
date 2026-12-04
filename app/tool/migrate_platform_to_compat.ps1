# 一次性迁移（v2，字符串级，不切分整文件）：
# 把直接访问 dart:io `Platform.<member>` 的地方改走统一兼容层 compat/platform.dart。
#
# 规则：
# - 只替换裸 `Platform.<已知成员>`，不动 PlatformDispatcher / PlatformException。
# - part 文件（`part of`）只替换令牌，不加 import；其父库统一引入 compat。
# - 跳过 compat/ 自身、ffi 专属 native barrel。
# - 插入 import 用字符串位置插入，保留原换行风格，不做整文件 split/join。

$ErrorActionPreference = 'Stop'
$lib = 'E:\肥鱼工作室\75-dsh-go-iOS\app\lib'
$member = 'operatingSystem|isIOS|isAndroid|isWindows|isMacOS|isLinux|isFuchsia|environment|pathSeparator|localeName|numberOfProcessors'
$rxTok = [regex]"(?<![A-Za-z0-9_])Platform\.($member)"
$rxPart = [regex]'(?m)^\s*part\s+of\s+''([^'']+)'''
$skipNames = @('companion_boot_time_native.dart')

$changed = @()
$partParents = @{}

Get-ChildItem $lib -Recurse -Filter *.dart | ForEach-Object {
  $file = $_.FullName
  if ($file -match '\\compat\\') { return }
  if ($skipNames -contains $_.Name) { return }

  $text = [IO.File]::ReadAllText($file)
  $tok = $rxTok.Matches($text)
  if ($tok.Count -eq 0) { return }

  $new = $rxTok.Replace($text, 'Plat.$1')
  $isCrlf = $text.Contains("`r`n")
  $nl = if ($isCrlf) { "`r`n" } else { "`n" }

  $partMatch = $rxPart.Match($text)
  $relDir = $file.Substring($lib.Length).TrimStart('\') | Split-Path -Parent
  if ([string]::IsNullOrEmpty($relDir)) { $up = '' } else { $up = '../' * (($relDir -split '\\').Count) }
  $importLine = "import '${up}compat/platform.dart';"

  if ($partMatch.Success) {
    # part 文件：不引入 import，记录父库
    $parent = $partMatch.Groups[1].Value
    $partParents[(Join-Path (Split-Path $file -Parent) $parent)] = $true
  } else {
    if (-not $new.Contains("compat/platform.dart'")) {
      $m = [regex]::Match($new, '(?m)^[ \t]*import\s')
      if ($m.Success) { $new = $new.Insert($m.Index, $importLine + $nl) }
      else { $new = $importLine + $nl + $new }
    }
  }

  [IO.File]::WriteAllText($file, $new, (New-Object Text.UTF8Encoding($false)))
  $changed += [pscustomobject]@{ File = $file.Substring($lib.Length+1); Replaced = $tok.Count; Part = $partMatch.Success }
}

# 确保 part 文件的父库引入 compat
foreach ($parent in $partParents.Keys) {
  if (-not (Test-Path $parent)) { continue }
  $ptext = [IO.File]::ReadAllText($parent)
  if ($ptext.Contains("compat/platform.dart'")) { continue }
  $pCrlf = $ptext.Contains("`r`n"); $pnl = if ($pCrlf) { "`r`n" } else { "`n" }
  $pRel = $parent.Substring($lib.Length).TrimStart('\') | Split-Path -Parent
  if ([string]::IsNullOrEmpty($pRel)) { $pup = '' } else { $pup = '../' * (($pRel -split '\\').Count) }
  $pImport = "import '${pup}compat/platform.dart';"
  $pm = [regex]::Match($ptext, '(?m)^[ \t]*import\s')
  if ($pm.Success) { $ptext = $ptext.Insert($pm.Index, $pImport + $pnl) } else { $ptext = $pImport + $pnl + $ptext }
  [IO.File]::WriteAllText($parent, $ptext, (New-Object Text.UTF8Encoding($false)))
  "PARENT import added: $($parent.Substring($lib.Length+1))"
}

$changed | Sort-Object File | Format-Table -AutoSize
"TOTAL changed files: $($changed.Count)"
