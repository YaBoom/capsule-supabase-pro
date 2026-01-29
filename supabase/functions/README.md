# Analyze Capsule - Edge Function 完整说明

## 📁 文件结构

```
supabase/
├── functions/
│   ├── .env.example              # 环境变量示例
│   ├── import_map.json           # Deno 导入映射
│   ├── DEPLOYMENT.md             # 快速部署指南
│   └── analyze-capsule/
│       ├── index.ts              # 主函数代码
│       ├── README.md             # 详细文档
│       ├── test.ps1              # Windows 测试脚本
│       └── test.sh               # Linux/Mac 测试脚本
```

## 🎯 功能概述

这个 Edge Function 实现了自动化的情绪分析流程：

1. **触发**: 当用户创建新的情绪胶囊时，通过 Database Webhook 自动触发
2. **分析**: 调用本地 Ollama AI (qwen2.5:7b) 进行情感分析
3. **提取**: 
   - 3个关键词（tags）
   - 心理学建议（summary）
   - 情感分数（sentiment_score: -1 到 1）
4. **更新**: 将分析结果写回数据库，标记为已分析

## 🔑 核心特性

### 1. 使用 Service Role Key
- 绕过 RLS (Row Level Security)
- 确保 Edge Function 有权限更新数据库
- 安全性：仅在服务端使用，不暴露给客户端

### 2. AI 分析
- 模型：Ollama qwen2.5:7b
- 本地部署，数据隐私有保障
- 可自定义 prompt 调整分析风格

### 3. 错误处理
- AI 解析失败时使用默认值
- 完整的错误日志
- CORS 支持

### 4. 数据格式
```typescript
interface AIResponse {
  tags: string;              // "关键词1, 关键词2, 关键词3"
  summary: string;           // "心理学建议"
  score: number;             // -1.0 到 1.0
}
```

## 🚀 快速开始

### 1. 安装依赖
```bash
# 安装 Supabase CLI
npm install -g supabase

# 安装 Ollama
# Windows: 下载 https://ollama.ai
# Mac: brew install ollama
# Linux: curl https://ollama.ai/install.sh | sh

# 拉取模型
ollama pull qwen2.5:7b
```

### 2. 配置环境变量
```bash
cd supabase/functions
cp .env.example .env
# 编辑 .env 填入你的 Supabase 信息
```

### 3. 本地测试
```bash
# 启动函数
supabase functions serve analyze-capsule --env-file supabase/functions/.env

# 运行测试（Windows）
cd analyze-capsule
.\test.ps1
```

### 4. 部署
```bash
# 部署函数
supabase functions deploy analyze-capsule

# 设置环境变量
supabase secrets set SUPABASE_URL=https://your-project.supabase.co
supabase secrets set SUPABASE_SERVICE_ROLE_KEY=your-service-role-key
```

### 5. 配置 Webhook
在 Supabase Dashboard → Database → Webhooks 中创建：
- Table: `capsules`
- Event: `Insert`
- Type: `Supabase Edge Function`
- Function: `analyze-capsule`

## 📊 数据库字段

确保 `capsules` 表包含以下字段：

```sql
CREATE TABLE capsules (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES auth.users NOT NULL,
  content TEXT NOT NULL,
  mood TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  
  -- AI 分析字段
  is_analyzed BOOLEAN DEFAULT FALSE,
  tags TEXT,
  summary TEXT,
  sentiment_score DECIMAL(3,2)
);
```

## 🔧 配置选项

### 修改 AI 模型
在 `index.ts` 中修改：
```typescript
model: 'qwen2.5:7b',  // 改为其他模型
```

### 修改 Ollama URL
```typescript
const ollamaResponse = await fetch('http://localhost:11434/api/chat', {
  // 改为云端 URL 或 ngrok URL
});
```

### 自定义 Prompt
修改 `systemPrompt` 变量来调整分析风格。

## ⚠️ 生产环境注意事项

### 1. Ollama 访问
云端 Edge Function 无法访问本地 Ollama，需要：
- 使用 ngrok 暴露本地端口（测试）
- 部署 Ollama 到云服务器（生产）
- 或使用云端 AI API（如 OpenAI）

### 2. 超时设置
Edge Functions 有执行时间限制，如果 AI 响应慢：
- 使用更快的模型
- 优化 prompt 长度
- 考虑异步队列处理

### 3. 安全性
- Service Role Key 不要提交到 Git
- 使用环境变量管理敏感信息
- 定期轮换密钥

## 📈 监控和日志

### 查看实时日志
```bash
supabase functions logs analyze-capsule --tail
```

### 日志内容
- Webhook 接收的数据
- Ollama API 调用
- AI 原始响应
- 数据库更新结果
- 错误信息

## 🐛 故障排查

### 问题：Ollama 连接失败
```bash
# 检查 Ollama 是否运行
curl http://localhost:11434/api/tags

# 检查模型
ollama list
```

### 问题：数据库更新失败
- 检查 Service Role Key 是否正确
- 检查表结构是否匹配
- 查看函数日志

### 问题：AI 返回格式错误
- 查看日志中的原始响应
- 调整 system prompt
- 代码已有默认值兜底

## 📚 相关文档

- [详细 README](./analyze-capsule/README.md)
- [部署指南](./DEPLOYMENT.md)
- [Supabase Edge Functions](https://supabase.com/docs/guides/functions)
- [Ollama API](https://github.com/ollama/ollama/blob/main/docs/api.md)

## 🎓 工作流程图

```
用户创建情绪胶囊
        ↓
数据插入 capsules 表
        ↓
触发 Database Webhook
        ↓
调用 analyze-capsule Edge Function
        ↓
检查 content 是否为空
        ↓
调用 Ollama AI 分析
        ↓
解析 AI 返回的 JSON
        ↓
使用 Service Role Key 更新数据库
        ↓
设置 is_analyzed = true
        ↓
完成
```

## 💡 扩展建议

1. **批量分析**: 添加定时任务分析历史未分析的记录
2. **多语言支持**: 根据内容语言选择不同的 prompt
3. **情绪趋势**: 分析用户的情绪变化趋势
4. **个性化建议**: 基于用户历史给出更个性化的建议
5. **通知功能**: 情绪低落时发送关怀通知

## 📝 许可证

MIT License
