-- ============================================
-- 触发器测试脚本
-- 在安装触发器后执行此脚本进行测试
-- ============================================

-- 步骤 1: 插入测试数据
-- 注意：需要替换 user_id 为你的实际用户 ID
INSERT INTO capsules (user_id, content, mood)
VALUES (
  (SELECT id FROM auth.users LIMIT 1),
  '测试触发器：今天天气很好，心情愉快！',
  '😊'
)
RETURNING id, content, created_at;

-- 步骤 2: 等待 2-3 秒后，查看结果
-- （手动等待，然后执行下面的查询）

-- 步骤 3: 查看最新插入的记录
SELECT 
  id,
  content,
  is_analyzed,
  tags,
  summary,
  sentiment_score,
  created_at
FROM capsules
ORDER BY created_at DESC
LIMIT 1;

-- 步骤 4: 查看 HTTP 请求队列（可能为空，因为请求可能已完成）
SELECT * FROM net.http_request_queue LIMIT 5;

-- ============================================
-- 如何解读结果
-- ============================================

/*
预期结果：

1. 插入成功后，应该看到新记录的 ID 和内容

2. 等待 2-3 秒后查询：
   - 如果 is_analyzed = true，tags、summary、sentiment_score 有值
     → 说明整个流程成功！✅
   
   - 如果 is_analyzed = false/NULL
     → 说明触发器或 Edge Function 有问题
     → 需要查看 Edge Function 日志

3. HTTP 请求队列可能为空（正常现象）
   - pg_net 会自动清除已完成的请求
   - 空队列不代表没有发送请求

下一步：
- 如果测试成功，回到前端刷新页面
- 如果测试失败，查看 Edge Function 日志：
  supabase functions logs analyze-capsule
*/
