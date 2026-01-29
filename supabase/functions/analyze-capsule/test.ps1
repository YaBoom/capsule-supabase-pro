# 测试 analyze-capsule Edge Function 的 PowerShell 脚本

Write-Host "=== 测试 analyze-capsule Edge Function ===" -ForegroundColor Yellow
Write-Host ""

# 1. 检查 Ollama 服务
Write-Host "1. 检查 Ollama 服务..." -ForegroundColor Yellow
try {
    $ollamaTest = Invoke-RestMethod -Uri "http://localhost:11434/api/tags" -Method Get -ErrorAction Stop
    Write-Host "✓ Ollama 服务正在运行" -ForegroundColor Green
    Write-Host ""
} catch {
    Write-Host "✗ Ollama 服务未运行，请先启动 Ollama" -ForegroundColor Red
    Write-Host "  运行命令: ollama serve" -ForegroundColor Gray
    Write-Host ""
    exit 1
}

# 2. 检查模型
Write-Host "2. 检查 qwen2.5:7b 模型..." -ForegroundColor Yellow
try {
    $models = ollama list
    if ($models -match "qwen2.5:7b") {
        Write-Host "✓ qwen2.5:7b 模型已安装" -ForegroundColor Green
        Write-Host ""
    } else {
        Write-Host "✗ qwen2.5:7b 模型未安装" -ForegroundColor Red
        Write-Host "  运行命令: ollama pull qwen2.5:7b" -ForegroundColor Gray
        Write-Host ""
        exit 1
    }
} catch {
    Write-Host "⚠ 无法检查模型列表，继续测试..." -ForegroundColor Yellow
    Write-Host ""
}

# 设置变量
$functionUrl = "http://localhost:54321/functions/v1/analyze-capsule"
$anonKey = "your-anon-key-here"  # 替换为你的 anon key

# 生成测试数据
$timestamp = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
$testId = "test-$timestamp"
$createdAt = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")

$testPayload = @{
    type = "INSERT"
    table = "capsules"
    record = @{
        id = $testId
        content = "今天心情很好，完成了很多工作，感觉很有成就感。虽然有点累，但是很开心。"
        mood = "😊"
        user_id = "test-user-123"
        created_at = $createdAt
        is_analyzed = $false
    }
    schema = "public"
    old_record = $null
} | ConvertTo-Json -Depth 10

Write-Host "3. 发送测试请求..." -ForegroundColor Yellow
Write-Host "URL: $functionUrl" -ForegroundColor Gray
Write-Host "Payload:" -ForegroundColor Gray
Write-Host $testPayload -ForegroundColor Gray
Write-Host ""

# 发送请求
try {
    $headers = @{
        "Authorization" = "Bearer $anonKey"
        "Content-Type" = "application/json"
    }

    $response = Invoke-RestMethod -Uri $functionUrl -Method Post -Headers $headers -Body $testPayload -ErrorAction Stop

    Write-Host "4. 响应结果:" -ForegroundColor Yellow
    Write-Host "HTTP Status: 200" -ForegroundColor Gray
    Write-Host "Response Body:" -ForegroundColor Gray
    $response | ConvertTo-Json -Depth 10 | Write-Host
    Write-Host ""
    Write-Host "✓ 测试成功！" -ForegroundColor Green

} catch {
    Write-Host "4. 响应结果:" -ForegroundColor Yellow
    Write-Host "✗ 测试失败" -ForegroundColor Red
    Write-Host "错误信息: $($_.Exception.Message)" -ForegroundColor Red
    
    if ($_.Exception.Response) {
        $statusCode = $_.Exception.Response.StatusCode.value__
        Write-Host "HTTP Status: $statusCode" -ForegroundColor Red
    }
    
    Write-Host ""
    exit 1
}
