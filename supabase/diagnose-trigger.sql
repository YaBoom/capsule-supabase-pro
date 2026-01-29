-- ============================================
-- 触发器详细诊断
-- ============================================

-- 1. 检查触发器是否存在
SELECT 
  trigger_name,
  event_manipulation,
  action_timing,
  event_object_table
FROM information_schema.triggers 
WHERE event_object_table = 'capsules';

-- 2. 检查触发器函数是否存在
SELECT 
  routine_name,
  routine_type,
  routine_definition
FROM information_schema.routines
WHERE routine_name = 'trigger_analyze_capsule';

-- 3. 查看触发器函数的完整定义
SELECT pg_get_functiondef(oid)
FROM pg_proc
WHERE proname = 'trigger_analyze_capsule';

-- 4. 检查 pg_net 扩展和权限
SELECT 
  extname,
  extversion,
  extowner::regrole AS owner
FROM pg_extension 
WHERE extname = 'pg_net';

-- 5. 测试触发器函数是否可以手动调用
-- 注意：这只是测试函数是否存在，不会真正发送请求
SELECT trigger_analyze_capsule();
