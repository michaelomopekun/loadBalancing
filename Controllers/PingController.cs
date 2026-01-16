using System.Diagnostics;
using Microsoft.AspNetCore.Mvc;

namespace LoadBalancing.Controllers;

[ApiController]
[Route("[controller]")]
public class PingController : ControllerBase
{
    [HttpGet]
    public async Task<IActionResult> Get()
    {
        var stopWatch = Stopwatch.StartNew();

        // Artificial delay between 50-100ms
        var delay = Random.Shared.Next(50, 101);
        await Task.Delay(delay);

        stopWatch.Stop();

        var latencyMs = stopWatch.ElapsedMilliseconds;

        Console.WriteLine($"[{DateTime.UtcNow:yyyy-MM-dd HH:mm:ss.fff}] Ping request - Latency: {latencyMs}ms, Artificial delay: {delay}ms");
        
        return Ok(new { message = "pong", delayMs = delay });
    }
}