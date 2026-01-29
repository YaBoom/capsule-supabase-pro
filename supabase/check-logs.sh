# 查看 Edge Function 日志

## 方法 1: 使用 Supabase CLI（推荐）

在项目根目录执行：

```bash
cd d:\workspaceForZhu\ai-code-pro\ｍood-capsule-supabase-pro
supabase functions logs analyze-capsule --limit 20
```

## 方法 2: 在 Supabase Dashboard 查看

1. 打开 Supabase Dashboard
2. 点击左侧菜单 **Edge Functions**
3. 点击 `analyze-capsule`
4. 点击 **Logs** 标签页
5. 查看最新的错误日志

---

## 常见的 500 错误原因

根据你的 Edge Function 代码，最可能的错误是：

### 1. 缺少 DASHSCOPE_API_KEY 环境变量

**错误日志：** "缺少 DASHSCOPE_API_KEY 环境变量"

**解决方案：**
```bash
supabase secrets set DASHSCOPE_API_KEY=your_dashscope_api_key
```

### 2. 通义千问 API 调用失败

**错误日志：** "通义千问 API 调用失败: 401" 或其他错误

**解决方案：** 检查 DASHSCOPE_API_KEY 是否正确

### 3. 数据库更新失败

**错误日志：** "更新数据库失败"

**解决方案：** 检查 RLS 策略或权限问题

---

## 下一步

请执行上面的命令查看日志，然后告诉我具体的错误信息！
