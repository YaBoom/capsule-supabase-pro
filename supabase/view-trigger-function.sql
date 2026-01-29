-- ============================================
-- 查看触发器函数的完整定义
-- ============================================

-- 查看触发器函数的源代码
SELECT pg_get_functiondef(oid)
FROM pg_proc
WHERE proname = 'trigger_analyze_capsule';

-- 这会显示触发器函数的完整代码
-- 请检查是否包含 Authorization 头
