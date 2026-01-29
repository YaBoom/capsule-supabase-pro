# 云端部署完整指南

本指南将帮助你将 Edge Function 和数据库 Webhook 部署到 Supabase 云端，使用阿里云通义千问 API 进行 AI 分析。

## 📋 准备工作清单

在开始之前，请确保你已经：

- [x] 安装了 Supabase CLI (`npm install -g supabase`)
- [x] 有一个 Supabase 项目（项目 ID: `ajtmkhktgzppgrqwttmi`）
- [x] 注册了阿里云账号并开通 DashScope 服务
- [x] 获取了阿里云 DashScope API Key

## 🚀 详细操作步骤

### 步骤 1：获取阿里云 DashScope API Key

1. **访问阿里云 DashScope 控制台**
   - 打开浏览器，访问：https://dashscope.console.aliyun.com/
   - 使用阿里云账号登录

2. **创建/获取 API Key**
   - 在左侧菜单找到 "API-KEY 管理"
   - 点击 "创建新的API-KEY"（如果还没有）
   - 复制生成的 API Key（格式类似：`sk-xxxxxxxxxxxxxx`）
   - ⚠️ **重要**：请妥善保存这个 Key，后面会用到

3. **确认服务开通**
   - 确保已开通通义千问服务
   - 查看免费额度或付费套餐状态

### 步骤 2：获取 Supabase Service Role Key

1. **打开 Supabase Dashboard**
   - 访问：https://supabase.com/dashboard/project/ajtmkhktgzppgrqwttmi/settings/api

2. **复制 Service Role Key**
   - 在 "Project API keys" 部分
   - 找到 **service_role** 密钥（不是 anon key）
   - 点击 "Reveal" 显示密钥
   - 复制完整的密钥（格式类似：`eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...`）

### 步骤 3：登录 Supabase CLI

打开 PowerShell 或命令提示符：

```powershell
# 登录 Supabase CLI
supabase login

# 会打开浏览器进行授权，按提示完成登录
```

### 步骤 4：链接项目

```powershell
# 进入项目目录
cd d:\workspaceForZhu\ai-code-pro\ｍood-capsule-supabase-pro

# 链接到你的 Supabase 项目
supabase link --project-ref ajtmkhktgzppgrqwttmi

# 如果提示输入数据库密码，请输入你创建项目时设置的密码
```

### 步骤 5：部署 Edge Function

```powershell
# 部署 analyze-capsule 函数到云端
supabase functions deploy analyze-capsule

# 等待部署完成，你会看到类似输出：
# Deployed Function analyze-capsule on project ajtmkhktgzppgrqwttmi
```

### 步骤 6：设置云端环境变量

```powershell
# 设置 Supabase URL
supabase secrets set SUPABASE_URL=https://ajtmkhktgzppgrqwttmi.supabase.co

# 设置 Service Role Key（替换为你在步骤2复制的密钥）
supabase secrets set SUPABASE_SERVICE_ROLE_KEY=你的-service-role-key

# 设置阿里云 DashScope API Key（替换为你在步骤1复制的密钥）
supabase secrets set DASHSCOPE_API_KEY=你的-dashscope-api-key

# 验证环境变量是否设置成功
supabase secrets list
```

### 步骤 7：创建数据库 Webhook Trigger

1. **打开 Supabase SQL Editor**
   - 访问：https://supabase.com/dashboard/project/ajtmkhktgzppgrqwttmi/sql/new

2. **执行以下 SQL 语句**

```sql
-- 1. 启用 pg_net 扩展（用于发送 HTTP 请求）
CREATE EXTENSION IF NOT EXISTS pg_net;

-- 2. 创建触发器函数
CREATE OR REPLACE FUNCTION trigger_analyze_capsule()
RETURNS TRIGGER AS $$
DECLARE
  request_id bigint;
  -- 云端 Edge Function URL
  edge_function_url text := 'https://ajtmkhktgzppgrqwttmi.supabase.co/functions/v1/analyze-capsule';
BEGIN
  -- 发送 POST 请求到 Edge Function
  SELECT net.http_post(
    url := edge_function_url,
    headers := jsonb_build_object(
      'Content-Type', 'application/json'
    ),
    body := jsonb_build_object(
      'type', 'INSERT',
      'table', 'capsules',
      'record', row_to_json(NEW),
      'schema', 'public',
      'old_record', NULL
    )
  ) INTO request_id;

  -- 记录请求 ID（用于调试）
  RAISE NOTICE 'HTTP 请求已发送到 Edge Function，request_id: %', request_id;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 3. 删除旧的触发器（如果存在）
DROP TRIGGER IF EXISTS on_capsule_insert ON capsules;

-- 4. 创建新的触发器，监听 capsules 表的 INSERT 事件
CREATE TRIGGER on_capsule_insert
  AFTER INSERT ON capsules
  FOR EACH ROW
  EXECUTE FUNCTION trigger_analyze_capsule();
```

3. **点击 "Run" 执行 SQL**
   - 如果成功，你会看到 "Success. No rows returned"

### 步骤 8：测试完整流程

#### 方法 1：通过前端应用测试

1. **启动你的 Next.js 应用**
   ```powershell
   cd d:\workspaceForZhu\ai-code-pro\ｍood-capsule-supabase-pro
   npm run dev
   ```

2. **在浏览器中打开应用**
   - 访问：http://localhost:3000
   - 登录你的账号

3. **创建一条新的情绪记录**
   - 输入一些内容，例如："今天天气很好，心情不错，完成了很多工作！"
   - 选择一个心情 emoji
   - 点击提交

4. **等待 AI 分析**
   - 刷新页面或等待几秒
   - 查看记录是否显示了：
     - ✅ 关键词标签（tags）
     - ✅ 心理建议（summary）
     - ✅ 情感分数（sentiment_score）

#### 方法 2：通过 SQL 直接测试

在 Supabase SQL Editor 中执行：

```sql
-- 插入一条测试数据
INSERT INTO capsules (user_id, content, mood)
VALUES (
  (SELECT id FROM auth.users LIMIT 1), -- 使用现有用户
  '今天完成了一个重要项目，感觉很有成就感！',
  '😊'
);

-- 等待 3-5 秒后，查询结果
SELECT 
  id, 
  content, 
  mood, 
  is_analyzed, 
  tags, 
  summary, 
  sentiment_score,
  created_at
FROM capsules
ORDER BY created_at DESC
LIMIT 1;
```

**预期结果**：
- `is_analyzed` 应该为 `true`
- `tags` 应该有 3 个关键词（例如："成就感, 项目, 完成"）
- `summary` 应该有心理学建议
- `sentiment_score` 应该是 0 到 1 之间的正数

### 步骤 9：查看日志和监控

#### 查看 Edge Function 日志

```powershell
# 实时查看日志
supabase functions logs analyze-capsule --tail

# 或者在 Dashboard 中查看
# https://supabase.com/dashboard/project/ajtmkhktgzppgrqwttmi/functions/analyze-capsule/logs
```

#### 查看数据库日志

访问：https://supabase.com/dashboard/project/ajtmkhktgzppgrqwttmi/logs/postgres-logs

## 🔍 故障排查

### 问题 1：Edge Function 部署失败

**可能原因**：
- Supabase CLI 未登录
- 项目未正确链接

**解决方案**：
```powershell
# 重新登录
supabase login

# 重新链接项目
supabase link --project-ref ajtmkhktgzppgrqwttmi

# 再次部署
supabase functions deploy analyze-capsule
```

### 问题 2：环境变量设置失败

**可能原因**：
- 密钥格式错误
- 权限不足

**解决方案**：
```powershell
# 查看当前设置的环境变量
supabase secrets list

# 删除错误的环境变量
supabase secrets unset DASHSCOPE_API_KEY

# 重新设置
supabase secrets set DASHSCOPE_API_KEY=你的正确密钥
```

### 问题 3：触发器未执行

**检查步骤**：

1. **确认触发器已创建**
   ```sql
   SELECT * FROM information_schema.triggers 
   WHERE trigger_name = 'on_capsule_insert';
   ```

2. **查看 pg_net 请求日志**
   ```sql
   SELECT * FROM net._http_response 
   ORDER BY created DESC 
   LIMIT 10;
   ```

3. **手动测试 Edge Function**
   ```powershell
   curl -i --location --request POST 'https://ajtmkhktgzppgrqwttmi.supabase.co/functions/v1/analyze-capsule' \
     --header 'Content-Type: application/json' \
     --data '{
       "type": "INSERT",
       "table": "capsules",
       "record": {
         "id": "test-id",
         "content": "测试内容",
         "mood": "😊",
         "user_id": "test-user",
         "created_at": "2024-01-01T00:00:00Z"
       },
       "schema": "public",
       "old_record": null
     }'
   ```

### 问题 4：AI 分析失败

**可能原因**：
- DASHSCOPE_API_KEY 无效
- API 额度用尽
- 网络连接问题

**解决方案**：

1. **验证 API Key**
   - 登录阿里云控制台
   - 检查 API Key 状态
   - 查看剩余额度

2. **查看详细错误日志**
   ```powershell
   supabase functions logs analyze-capsule --tail
   ```

3. **检查 API 调用限制**
   - 免费版有调用频率限制
   - 考虑升级付费套餐

## 📊 监控和维护

### 查看函数调用统计

访问：https://supabase.com/dashboard/project/ajtmkhktgzppgrqwttmi/functions/analyze-capsule

可以看到：
- 调用次数
- 成功率
- 平均响应时间
- 错误日志

### 更新函数代码

如果需要修改代码：

```powershell
# 1. 修改代码文件
# 编辑 supabase/functions/analyze-capsule/index.ts

# 2. 重新部署
supabase functions deploy analyze-capsule

# 3. 查看日志确认更新
supabase functions logs analyze-capsule --tail
```

### 成本监控

1. **Supabase 使用量**
   - 访问：https://supabase.com/dashboard/project/ajtmkhktgzppgrqwttmi/settings/billing
   - 查看 Edge Functions 调用次数
   - 查看数据库存储和带宽

2. **阿里云 API 使用量**
   - 访问：https://dashscope.console.aliyun.com/
   - 查看 API 调用统计
   - 监控费用

## ✅ 部署完成检查清单

- [ ] Edge Function 已成功部署
- [ ] 环境变量已正确设置（SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, DASHSCOPE_API_KEY）
- [ ] 数据库触发器已创建
- [ ] 测试插入数据能触发 AI 分析
- [ ] AI 分析结果正确写入数据库
- [ ] 前端能正确显示分析结果
- [ ] 日志中没有错误信息

## 🎯 下一步优化建议

1. **添加错误重试机制**
   - 处理 API 调用失败的情况
   - 实现指数退避重试

2. **优化性能**
   - 调整 AI prompt 减少响应时间
   - 考虑使用更快的模型（如 qwen-turbo）

3. **增强监控**
   - 设置告警通知
   - 定期检查 API 使用量

4. **数据备份**
   - 定期备份数据库
   - 导出重要数据

## 📚 相关文档

- [Supabase Edge Functions 文档](https://supabase.com/docs/guides/functions)
- [阿里云通义千问 API 文档](https://help.aliyun.com/zh/dashscope/)
- [pg_net 扩展文档](https://github.com/supabase/pg_net)

---

**部署完成！** 🎉

如有问题，请查看日志或参考故障排查部分。
