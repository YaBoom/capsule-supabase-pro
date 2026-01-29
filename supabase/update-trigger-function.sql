-- ============================================
-- 更新触发器函数（添加 Authorization 头）
-- 不需要删除触发器，只更新函数即可
-- ============================================

CREATE OR REPLACE FUNCTION trigger_analyze_capsule()
RETURNS TRIGGER AS $$
DECLARE
  request_id bigint;
  edge_function_url text := 'https://ajtmkhktgzppgrqwttmi.supabase.co/functions/v1/analyze-capsule';
  anon_key text := 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImFqdG1raGt0Z3pwcGdycXd0dG1pIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc2OTQ2MTcyMiwiZXhwIjoyMDg1MDM3NzIyfQ.mnxN4TEoIv-vyzqVx6nh7FQot__yNBl3YE3vT7IHFL8';
BEGIN
  -- 记录触发器被调用
  RAISE NOTICE '🔔 触发器被调用，capsule ID: %', NEW.id;
  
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
SELECT '✅ 触发器函数已更新！' AS status;
