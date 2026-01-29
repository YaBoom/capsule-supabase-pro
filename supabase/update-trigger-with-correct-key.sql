-- ============================================
-- 更新触发器函数（使用正确的 Anon Key）
-- ============================================

-- ⚠️ 重要：请将下面的 'YOUR_REAL_ANON_KEY_HERE' 替换为你的真实 Anon Key
-- 
-- 如何获取 Anon Key：
-- 1. 打开 Supabase Dashboard
-- 2. 进入 Project Settings → API
-- 3. 复制 "anon" / "public" key（以 eyJ 开头的长字符串）
-- 
-- 正确的格式示例：
-- eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImFqdG1raGt0Z3pwcGdycXd0dG1pIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Mzc5NTI3NTcsImV4cCI6MjA1MzUyODc1N30.XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX

CREATE OR REPLACE FUNCTION trigger_analyze_capsule()
RETURNS TRIGGER AS $$
DECLARE
  request_id bigint;
  edge_function_url text := 'https://ajtmkhktgzppgrqwttmi.supabase.co/functions/v1/analyze-capsule';
  -- ⚠️ 请替换下面的 YOUR_REAL_ANON_KEY_HERE 为你的真实 Anon Key
  anon_key text := 'YOUR_REAL_ANON_KEY_HERE';
BEGIN
  -- 记录触发器被调用
  RAISE NOTICE '🔔 触发器被调用，capsule ID: %', NEW.id;
  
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
  RAISE NOTICE '✅ HTTP 请求已发送，request_id: %', request_id;

  RETURN NEW;
EXCEPTION
  WHEN OTHERS THEN
    -- 即使发送失败也不影响插入操作
    RAISE WARNING '❌ 发送 HTTP 请求失败: %', SQLERRM;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 验证函数已更新
SELECT '✅ 触发器函数已更新！请测试插入数据' AS status;
