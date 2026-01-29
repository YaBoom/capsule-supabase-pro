-- ============================================
-- 修复后的数据库 Webhook Trigger
-- 添加了 Authorization 头以确保请求能被 Edge Function 接受
-- ============================================

-- 1. 启用 pg_net 扩展（用于发送 HTTP 请求）
CREATE EXTENSION IF NOT EXISTS pg_net;

-- 2. 创建触发器函数（修复版）
CREATE OR REPLACE FUNCTION trigger_analyze_capsule()
RETURNS TRIGGER AS $$
DECLARE
  request_id bigint;
  -- 云端 Edge Function URL
  edge_function_url text := 'https://ajtmkhktgzppgrqwttmi.supabase.co/functions/v1/analyze-capsule';
  -- Supabase Anon Key（用于认证）
  anon_key text := 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImFqdG1raGt0Z3pwcGdycXd0dG1pIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Mzc5NTI3NTcsImV4cCI6MjA1MzUyODc1N30.sb_publishable_n5ACcm43M4JGSNBTkEUIGA__lo3TrQm';
BEGIN
  -- 发送 POST 请求到 Edge Function（添加了 Authorization 头）
  SELECT net.http_post(
    url := edge_function_url,
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'Authorization', 'Bearer ' || anon_key,
      'apikey', anon_key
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
  RAISE NOTICE 'HTTP 请求已发送到 Edge Function，request_id: %, url: %', request_id, edge_function_url;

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
-- 调试查询：查看 HTTP 请求日志
-- ============================================

-- 查看最近的 HTTP 请求记录
SELECT 
  id,
  url,
  method,
  status_code,
  error_msg,
  created
FROM net.http_request_queue
ORDER BY created DESC
LIMIT 5;
