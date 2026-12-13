# 공유본 HTML을 GitHub Pages에 올리는 스크립트
# 사용법:  .\올리기.ps1            → 다운로드 폴더에서 가장 최근 공유본을 찾아 올려요
#          .\올리기.ps1 파일경로   → 지정한 파일을 올려요
param([string]$File)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot

if (-not $File) {
  $dl = Join-Path $env:USERPROFILE 'Downloads'
  $f = Get-ChildItem $dl -Filter '*포트폴리오*.html' | Where-Object { $_.Name -notlike '*편집본*' } |
       Sort-Object LastWriteTime -Descending | Select-Object -First 1
  if (-not $f) { Write-Host '다운로드 폴더에서 공유본을 찾지 못했어요. 파일 경로를 직접 적어주세요.'; exit 1 }
  $File = $f.FullName
}
if (-not (Test-Path $File)) { Write-Host "파일이 없어요: $File"; exit 1 }

# 편집본을 실수로 올리지 않도록 공유본인지 확인
$text = [IO.File]::ReadAllText($File, [Text.Encoding]::UTF8)
if ($text -notmatch '"mode":"view"') {
  Write-Host '이 파일은 공유본이 아니에요(편집 기능이 들어 있어요). 편집 모드 → [공유본 내보내기]로 만든 파일을 올려주세요.'
  exit 1
}

Copy-Item $File (Join-Path $here 'index.html') -Force
if (-not (Test-Path (Join-Path $here '.nojekyll'))) { New-Item (Join-Path $here '.nojekyll') -ItemType File | Out-Null }
$mb = [math]::Round((Get-Item $File).Length / 1MB, 1)
Write-Host "올릴 파일: $File ($mb MB)"

Push-Location $here
try {
  git add index.html .nojekyll README.md 올리기.ps1
  git diff --cached --quiet
  if ($LASTEXITCODE -eq 0) { Write-Host '바뀐 내용이 없어서 올리지 않았어요.'; exit 0 }
  git commit -q -m ("포트폴리오 업데이트 " + (Get-Date -Format 'yyyy-MM-dd HH:mm'))
  # 첫 배포 때는 연결할 원격 브랜치를 같이 정해준다
  git push -q -u origin main
  if ($LASTEXITCODE -ne 0) { Write-Host '올리기에 실패했어요. 위 메시지를 확인해주세요.'; exit 1 }
  $remote = git remote get-url origin
  if ($remote -match 'github\.com[:/]([^/]+)/(.+?)(\.git)?/?$') {
    $u = $Matches[1].ToLower(); $r = $Matches[2]
    $url = if ($r -ieq "$u.github.io") { "https://$u.github.io/" } else { "https://$u.github.io/$r/" }
    Write-Host "올렸어요. 1~2분 뒤 반영돼요: $url"
  } else { Write-Host '올렸어요.' }
} finally { Pop-Location }
