-- ============================================
-- 完整的触发器创建脚本（包含所有依赖）
-- 请在 Supabase Dashboard 的 SQL Editor 中执行
-- ============================================

-- 步骤 1: 启用 pg_net 扩展
CREATE EXTENSION IF NOT EXISTS pg_net;

-- 步骤 2: 删除旧的触发器和函数（如果存在）
DROP TRIGGER IF EXISTS on_capsule_insert ON capsules;
DROP FUNCTION IF EXISTS trigger_analyze_capsule();

-- 步骤 3: 创建新的触发器函数
CREATE OR REPLACE FUNCTION trigger_analyze_capsule()
RETURNS TRIGGER AS $$
DECLARE
  request_id bigint;
  edge_function_url text := 'https://ajtmkhktgzppgrqwttmi.supabase.co/functions/v1/analyze-capsule';
  anon_key text := 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImFqdG1raGt0Z3pwcGdycXd0dG1pIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Mzc5NTI3NTcsImV4cCI6MjA1MzUyODc1N30.sb_publishable_n5ACcm43M4JGSNBTkEUIGA__lo3TrQm';
BEGIN
  -- 记录触发器被调用（用于调试）
  RAISE NOTICE '触发器被调用，capsule ID: %', NEW.id;
  
  -- 发送 POST 请求到 Edge Function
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

  -- 记录请求 ID
  RAISE NOTICE 'HTTP 请求已发送，request_id: %', request_id;

  RETURN NEW;
EXCEPTION
  WHEN OTHERS THEN
    -- 即使发送失败也不影响插入操作
    RAISE WARNING '发送 HTTP 请求失败: %', SQLERRM;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 步骤 4: 创建触发器
CREATE TRIGGER on_capsule_insert
  AFTER INSERT ON capsules
  FOR EACH ROW
  EXECUTE FUNCTION trigger_analyze_capsule();

-- 步骤 5: 验证触发器创建成功
SELECT 
  trigger_name,
  event_manipulation,
  action_timing,
  event_object_table
FROM information_schema.triggers 
WHERE trigger_name = 'on_capsule_insert';

-- 如果看到一条记录，说明触发器创建成功！✅
