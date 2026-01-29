# 快速部署指南

## 📋 前置准备清单

- [ ] 已安装 Supabase CLI (`npm install -g supabase`)
- [ ] 已安装 Ollama 并运行 (`ollama serve`)
- [ ] 已拉取 qwen2.5:7b 模型 (`ollama pull qwen2.5:7b`)
- [ ] 已登录 Supabase CLI (`supabase login`)

## 🚀 快速部署步骤

### 1. 配置环境变量

复制环境变量模板：
```bash
cd supabase/functions
cp .env.example .env
```

编辑 `.env` 文件，填入你的 Supabase 信息：
```env
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_SERVICE_ROLE_KEY=your-service-role-key
```

### 2. 本地测试

启动本地 Edge Function：
```bash
supabase functions serve analyze-capsule --env-file supabase/functions/.env
```

在另一个终端运行测试（Windows PowerShell）：
```powershell
cd supabase/functions/analyze-capsule
.\test.ps1
```

### 3. 部署到 Supabase

链接项目（首次部署需要）：
```bash
supabase link --project-ref your-project-ref
```

部署函数：
```bash
supabase functions deploy analyze-capsule
```

设置云端环境变量：
```bash
supabase secrets set SUPABASE_URL=https://your-project.supabase.co
supabase secrets set SUPABASE_SERVICE_ROLE_KEY=your-service-role-key
```

### 4. 配置数据库 Webhook

在 Supabase Dashboard 中：

1. 进入 **Database** → **Webhooks**
2. 点击 **Create a new hook**
3. 填写配置：
   - **Name**: `analyze-capsule-on-insert`
   - **Table**: `capsules`
   - **Events**: 勾选 ✅ **Insert**
   - **Type**: `Supabase Edge Function`
   - **Edge Function**: 选择 `analyze-capsule`

4. 点击 **Create webhook**

### 5. 测试完整流程

在你的应用中创建一条新的情绪记录，然后检查：

1. 数据库中该记录的 `is_analyzed` 字段是否变为 `true`
2. `tags`、`summary`、`sentiment_score` 字段是否已填充

查看函数日志：
```bash
supabase functions logs analyze-capsule --tail
```

## ⚠️ 重要注意事项

### Ollama 访问问题

如果部署到云端，Edge Function 无法直接访问本地 Ollama。解决方案：

**方案 A：使用 ngrok（推荐用于测试）**
```bash
# 安装 ngrok: https://ngrok.com/download
ngrok http 11434
```

然后修改 `index.ts` 中的 Ollama URL：
```typescript
const ollamaResponse = await fetch('https://your-ngrok-url.ngrok.io/api/chat', {
  // ...
});
```

**方案 B：部署 Ollama 到云服务器（推荐用于生产）**
1. 在云服务器上安装 Ollama
2. 配置防火墙允许访问
3. 修改代码中的 API 地址

**方案 C：使用云端 AI API**
- 替换为 OpenAI API
- 或使用其他云端 AI 服务

## 🔍 故障排查

### 查看实时日志
```bash
supabase functions logs analyze-capsule --tail
```

### 常见问题

**问题 1：Ollama 连接超时**
- 检查 Ollama 是否运行
- 检查防火墙设置
- 使用 ngrok 暴露端口

**问题 2：数据库更新失败**
- 检查 Service Role Key 是否正确
- 检查表结构是否包含所需字段
- 查看函数日志获取详细错误

**问题 3：AI 返回格式错误**
- 查看日志中的原始 AI 响应
- 调整 system prompt
- 代码已包含默认值兜底逻辑

## 📊 监控和维护

### 查看函数调用统计
在 Supabase Dashboard → Edge Functions → analyze-capsule 中查看：
- 调用次数
- 成功率
- 平均响应时间

### 更新函数
修改代码后重新部署：
```bash
supabase functions deploy analyze-capsule
```

### 删除函数
```bash
supabase functions delete analyze-capsule
```

## 🎯 下一步

- [ ] 配置错误告警
- [ ] 添加重试机制
- [ ] 优化 AI prompt
- [ ] 添加更多情感分析维度
- [ ] 实现批量分析功能

## 📚 相关文档

- [Supabase Edge Functions 文档](https://supabase.com/docs/guides/functions)
- [Ollama API 文档](https://github.com/ollama/ollama/blob/main/docs/api.md)
- [Deno 文档](https://deno.land/manual)
