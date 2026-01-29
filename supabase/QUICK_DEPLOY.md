# 🚀 快速部署参考卡片

## 一、准备阶段

### 1.1 获取阿里云 API Key
```
访问：https://dashscope.console.aliyun.com/
位置：API-KEY 管理 → 创建新的API-KEY
格式：sk-xxxxxxxxxxxxxx
```

### 1.2 获取 Supabase Service Role Key
```
访问：https://supabase.com/dashboard/project/ajtmkhktgzppgrqwttmi/settings/api
位置：Project API keys → service_role → Reveal
格式：eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
```

## 二、部署命令（按顺序执行）

```powershell
# 1. 登录 Supabase
supabase login

# 2. 进入项目目录
cd d:\workspaceForZhu\ai-code-pro\ｍood-capsule-supabase-pro

# 3. 链接项目
supabase link --project-ref ajtmkhktgzppgrqwttmi

# 4. 部署 Edge Function
supabase functions deploy analyze-capsule

# 5. 设置环境变量（替换为你的实际密钥）
supabase secrets set SUPABASE_URL=https://ajtmkhktgzppgrqwttmi.supabase.co
supabase secrets set SUPABASE_SERVICE_ROLE_KEY=你的-service-role-key
supabase secrets set DASHSCOPE_API_KEY=你的-dashscope-api-key

# 6. 验证环境变量
supabase secrets list
```

## 三、创建数据库 Trigger

### 方法 1：使用 SQL 文件
```
1. 打开：https://supabase.com/dashboard/project/ajtmkhktgzppgrqwttmi/sql/new
2. 复制文件内容：supabase/create-webhook-trigger.sql
3. 粘贴到 SQL Editor
4. 点击 "Run"
```

### 方法 2：直接执行 SQL
```sql
CREATE EXTENSION IF NOT EXISTS pg_net;

CREATE OR REPLACE FUNCTION trigger_analyze_capsule()
RETURNS TRIGGER AS $$
DECLARE
  request_id bigint;
  edge_function_url text := 'https://ajtmkhktgzppgrqwttmi.supabase.co/functions/v1/analyze-capsule';
BEGIN
  SELECT net.http_post(
    url := edge_function_url,
    headers := jsonb_build_object('Content-Type', 'application/json'),
    body := jsonb_build_object(
      'type', 'INSERT',
      'table', 'capsules',
      'record', row_to_json(NEW),
      'schema', 'public',
      'old_record', NULL
    )
  ) INTO request_id;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_capsule_insert ON capsules;

CREATE TRIGGER on_capsule_insert
  AFTER INSERT ON capsules
  FOR EACH ROW
  EXECUTE FUNCTION trigger_analyze_capsule();
```

## 四、测试验证

### 4.1 通过前端测试
```powershell
# 启动应用
npm run dev

# 访问 http://localhost:3000
# 创建一条新的情绪记录
# 等待 3-5 秒刷新查看结果
```

### 4.2 通过 SQL 测试
```sql
-- 插入测试数据
INSERT INTO capsules (user_id, content, mood)
VALUES (
  (SELECT id FROM auth.users LIMIT 1),
  '今天完成了一个重要项目，感觉很有成就感！',
  '😊'
);

-- 查询结果（等待 3-5 秒）
SELECT id, content, is_analyzed, tags, summary, sentiment_score
FROM capsules
ORDER BY created_at DESC
LIMIT 1;
```

### 4.3 查看日志
```powershell
# 实时查看 Edge Function 日志
supabase functions logs analyze-capsule --tail

# 或访问 Dashboard
# https://supabase.com/dashboard/project/ajtmkhktgzppgrqwttmi/functions/analyze-capsule/logs
```

## 五、常见问题速查

| 问题 | 解决方案 |
|------|---------|
| 部署失败 | `supabase login` 重新登录 |
| 环境变量错误 | `supabase secrets list` 检查，`supabase secrets unset KEY_NAME` 删除后重设 |
| 触发器未执行 | 检查 SQL 是否执行成功，查看 `information_schema.triggers` |
| AI 分析失败 | 检查 DASHSCOPE_API_KEY 是否正确，查看日志 |
| 数据库更新失败 | 检查 SUPABASE_SERVICE_ROLE_KEY 是否正确 |

## 六、重要链接

- **Supabase Dashboard**: https://supabase.com/dashboard/project/ajtmkhktgzppgrqwttmi
- **SQL Editor**: https://supabase.com/dashboard/project/ajtmkhktgzppgrqwttmi/sql/new
- **Edge Functions**: https://supabase.com/dashboard/project/ajtmkhktgzppgrqwttmi/functions
- **阿里云 DashScope**: https://dashscope.console.aliyun.com/
- **API 设置**: https://supabase.com/dashboard/project/ajtmkhktgzppgrqwttmi/settings/api

## 七、部署检查清单

- [ ] 获取了阿里云 DashScope API Key
- [ ] 获取了 Supabase Service Role Key
- [ ] 成功登录 Supabase CLI
- [ ] 成功链接项目
- [ ] 成功部署 Edge Function
- [ ] 成功设置 3 个环境变量
- [ ] 成功创建数据库 Trigger
- [ ] 测试插入数据能触发分析
- [ ] 前端能正确显示分析结果

---

**完整文档**: 查看 `CLOUD_DEPLOYMENT_GUIDE.md`
