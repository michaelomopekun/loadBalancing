param(
    [int]$Requests = 100,
    [int]$Concurrent = 10,
    [string]$Url = "http://localhost:5000/ping"
)

Add-Type -AssemblyName System.Net.Http

$client = [System.Net.Http.HttpClient]::new()
$semaphore = [System.Threading.SemaphoreSlim]::new($Concurrent, $Concurrent)

$latencies = [System.Collections.Concurrent.ConcurrentBag[int]]::new()
$failed = 0
$globalSw = [System.Diagnostics.Stopwatch]::StartNew()

# Proper Task list
$tasks = @()

for ($i = 0; $i -lt $Requests; $i++) {
    $task = [System.Threading.Tasks.Task]::Run({
        $semaphore.Wait()
        try {
            $sw = [System.Diagnostics.Stopwatch]::StartNew()
            $resp = $client.GetAsync($Url).GetAwaiter().GetResult()
            $sw.Stop()

            if ($resp.IsSuccessStatusCode) {
                $latencies.Add($sw.ElapsedMilliseconds)
            } else {
                [System.Threading.Interlocked]::Increment([ref]$failed)
            }
        }
        catch {
            [System.Threading.Interlocked]::Increment([ref]$failed)
        }
        finally {
            $semaphore.Release()
        }
    })
    $tasks += $task
}

# Convert to proper array of Task before WaitAll
[System.Threading.Tasks.Task]::WaitAll($tasks)

$globalSw.Stop()

$success = $latencies.Count
$avg = if ($success) { [Math]::Round(($latencies | Measure-Object -Average).Average,2) } else { 0 }
$max = if ($success) { ($latencies | Measure-Object -Maximum).Maximum } else { 0 }
$min = if ($success) { ($latencies | Measure-Object -Minimum).Minimum } else { 0 }

Write-Host "`n=== Load Test Results ==="
Write-Host "Total Requests: $Requests"
Write-Host "Successful: $success"
Write-Host "Failed: $failed"
Write-Host "Total Time: $($globalSw.ElapsedMilliseconds)ms"
Write-Host "Avg Latency: ${avg}ms"
Write-Host "Min Latency: ${min}ms"
Write-Host "Max Latency: ${max}ms"
Write-Host "Requests/sec: $([Math]::Round($success / ($globalSw.ElapsedMilliseconds / 1000),2))"
