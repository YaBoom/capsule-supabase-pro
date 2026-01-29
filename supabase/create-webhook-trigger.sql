-- ============================================
-- 创建数据库 Webhook Trigger
-- 用于在插入新的 capsule 时自动调用 Edge Function
-- ============================================

-- 1. 启用 pg_net 扩展（用于发送 HTTP 请求）
CREATE EXTENSION IF NOT EXISTS pg_net;

-- 2. 创建触发器函数
CREATE OR REPLACE FUNCTION trigger_analyze_capsule()
RETURNS TRIGGER AS $$
DECLARE
  request_id bigint;
  -- 云端 Edge Function URL（请根据你的项目 ID 修改）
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

-- ============================================
-- 验证触发器是否创建成功
-- ============================================

-- 查看触发器信息
SELECT 
  trigger_name, 
  event_manipulation, 
  event_object_table,
  action_statement
FROM information_schema.triggers 
WHERE trigger_name = 'on_capsule_insert';

-- ============================================
-- 测试触发器（可选）
-- ============================================

-- 插入一条测试数据
-- 注意：需要替换 user_id 为你的实际用户 ID
/*
INSERT INTO capsules (user_id, content, mood)
VALUES (
  (SELECT id FROM auth.users LIMIT 1),
  '今天完成了一个重要项目，感觉很有成就感！',
  '😊'
);

-- 等待 3-5 秒后，查询结果验证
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
*/
