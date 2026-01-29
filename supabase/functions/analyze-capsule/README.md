# Analyze Capsule Edge Function

这个 Deno Edge Function 用于自动分析情绪胶囊内容，使用阿里云通义千问 (qwen-max) 进行情感分析。

## 功能

1. 接收 Supabase Database Webhook 触发的新记录
2. 检查内容是否为空
3. 调用阿里云通义千问 API (qwen-max) 进行分析
4. 提取关键词、生成心理学建议、计算情感分数
5. 更新数据库记录

## 前置要求

1. **安装 Supabase CLI**
   ```bash
   npm install -g supabase
   ```

2. **获取阿里云 DashScope API Key**
   - 访问：https://dashscope.console.aliyun.com/
   - 注册/登录阿里云账号
   - 进入 DashScope 控制台
   - 在 "API-KEY 管理" 中创建或获取 API Key

3. **登录 Supabase CLI**
   ```bash
   supabase login
   ```

## 环境变量配置

在 `supabase/functions/.env` 文件中配置：

```env
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_SERVICE_ROLE_KEY=your-service-role-key
DASHSCOPE_API_KEY=your-dashscope-api-key
```

**获取 Supabase Service Role Key：**
1. 打开 Supabase Dashboard
2. 进入 Settings > API
3. 复制 `service_role` key（注意不是 `anon` key）

**获取阿里云 DashScope API Key：**
1. 访问 https://dashscope.console.aliyun.com/
2. 登录后进入 "API-KEY 管理"
3. 创建或复制现有的 API Key

## 本地测试

1. **启动本地 Supabase**
   ```bash
   supabase start
   ```

2. **运行 Edge Function**
   ```bash
   supabase functions serve analyze-capsule --env-file supabase/functions/.env
   ```

3. **测试 Webhook**
   ```bash
   curl -i --location --request POST 'http://localhost:54321/functions/v1/analyze-capsule' \
     --header 'Authorization: Bearer YOUR_ANON_KEY' \
     --header 'Content-Type: application/json' \
     --data '{
       "type": "INSERT",
       "table": "capsules",
       "record": {
         "id": "test-id",
         "content": "今天心情很好，完成了很多工作",
         "mood": "😊",
         "user_id": "test-user",
         "created_at": "2024-01-01T00:00:00Z"
       },
       "schema": "public",
       "old_record": null
     }'
   ```

## 部署到 Supabase

1. **链接项目**
   ```bash
   supabase link --project-ref your-project-ref
   ```

2. **部署函数**
   ```bash
   supabase functions deploy analyze-capsule
   ```

3. **设置环境变量**
   ```bash
   supabase secrets set SUPABASE_URL=https://your-project.supabase.co
   supabase secrets set SUPABASE_SERVICE_ROLE_KEY=your-service-role-key
   ```

## 配置 Database Webhook

在 Supabase Dashboard 中配置 Webhook：

1. 进入 Database > Webhooks
2. 点击 "Create a new hook"
3. 配置如下：
   - **Name**: `analyze-capsule-on-insert`
   - **Table**: `capsules`
   - **Events**: 勾选 `Insert`
   - **Type**: `Supabase Edge Function`
   - **Edge Function**: 选择 `analyze-capsule`
   - **HTTP Headers**: 
     ```
     Content-Type: application/json
     ```

## 注意事项

### 1. API Key 安全

- **DASHSCOPE_API_KEY**: 阿里云通义千问 API 密钥
  - 通过环境变量管理，不要硬编码
  - 不要提交到 Git 仓库
  - 在 Supabase 云端使用 `supabase secrets set` 设置

### 2. Service Role Key 权限

- Service Role Key 可以绕过 RLS，拥有完全访问权限
- 请妥善保管，不要泄露
- 不要提交到 Git 仓库

### 3. API 调用限制

阿里云通义千问 API 有调用频率限制，请注意：
- 免费额度和付费套餐的限制
- 合理设置错误重试机制
- 监控 API 使用量

## AI 响应格式

AI 返回的 JSON 格式：

```json
{
  "tags": "关键词1, 关键词2, 关键词3",
  "summary": "心理学建议总结（50字以内）",
  "score": 0.8
}
```

- `tags`: 字符串类型，用中文逗号分隔
- `summary`: 简洁的心理学建议
- `score`: -1（极度消极）到 1（极度积极）

## 故障排查

### 查看日志
```bash
supabase functions logs analyze-capsule
```

### 常见问题

1. **通义千问 API 调用失败**
   - 检查 DASHSCOPE_API_KEY 是否正确
   - 检查 API Key 是否有足够的额度
   - 查看日志中的详细错误信息

2. **数据库更新失败**
   - 检查 Service Role Key 是否正确
   - 检查表结构是否匹配

3. **AI 返回格式错误**
   - 查看日志中的原始响应
   - 调整 system prompt
   - 使用默认值兜底

## 许可证

MIT
