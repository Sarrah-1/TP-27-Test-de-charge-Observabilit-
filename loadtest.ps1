param(
  [int]$BookId = 1,
  [int]$Requests = 50
)

$Ports = @(8081, 8083, 8084)

Write-Host "== Load test =="
Write-Host "BookId=$BookId Requests=$Requests"
Write-Host "Ports=$($Ports -join ',')"
Write-Host ""

$jobs = @()

for ($i=1; $i -le $Requests; $i++) {
  $port = $Ports[$i % 3]
  $url = "http://localhost:$port/api/books/$BookId/borrow"

  $jobs += Start-Job -ScriptBlock {
    param($u, $p)
    try {
      $resp = Invoke-WebRequest -Uri $u -Method POST -UseBasicParsing -TimeoutSec 60
      [PSCustomObject]@{ Port=$p; Status=[int]$resp.StatusCode; Body=$resp.Content }
    } catch {
      if ($_.Exception.Response -ne $null) {
        $status = [int]$_.Exception.Response.StatusCode.value__
        $body = $_.ErrorDetails.Message
        if (-not $body) {
          try {
            $reader = New-Object IO.StreamReader($_.Exception.Response.GetResponseStream())
            $body = $reader.ReadToEnd()
          } catch { $body = "" }
        }
        [PSCustomObject]@{ Port=$p; Status=$status; Body=$body }
      } else {
        [PSCustomObject]@{ Port=$p; Status=-1; Body=$_.Exception.Message }
      }
    }
  } -ArgumentList $url, $port
}

$results = $jobs | Wait-Job | Receive-Job
$jobs | Remove-Job

$success  = @($results | Where-Object {$_.Status -eq 200})
$conflict = @($results | Where-Object {$_.Status -eq 409})
$other    = @($results | Where-Object {$_.Status -ne 200 -and $_.Status -ne 409})
$fallback = @($success | Where-Object {$_.Body -match '"price":0\.0'})

Write-Host "== Résultats =="
Write-Host "Success (200):  $($success.Count)"
Write-Host "Conflict (409): $($conflict.Count)"
Write-Host "Other:          $($other.Count)"
Write-Host "Success avec price=0.0 (fallback): $($fallback.Count)"

if ($success.Count -gt 0) {
  Write-Host ""
  Write-Host "Exemple de réponse 200 :"
  Write-Host $success[0].Body
}
if ($other.Count -gt 0) {
  Write-Host ""
  Write-Host "Erreurs à diagnostiquer :"
  $other | Select-Object -First 5 | Format-Table Port, Status, Body -AutoSize
}
