# 完整使用示例

## 📝 完整工作流程演示

### 1. 用户创建情绪记录

用户在前端界面输入：
- **内容**: "今天完成了一个重要项目，虽然过程很辛苦，但最终成功了，感觉很有成就感！"
- **心情**: 😊

点击提交后，数据插入到 `capsules` 表：

```sql
INSERT INTO capsules (user_id, content, mood, is_analyzed)
VALUES (
  'user-123',
  '今天完成了一个重要项目，虽然过程很辛苦，但最终成功了，感觉很有成就感！',
  '😊',
  false
);
```

### 2. Database Webhook 触发

Supabase 检测到新记录插入，自动触发 Webhook，调用 `analyze-capsule` Edge Function。

### 3. Edge Function 处理

```typescript
// 1. 接收 Webhook 数据
const payload = {
  type: 'INSERT',
  table: 'capsules',
  record: {
    id: 'abc-123',
    content: '今天完成了一个重要项目...',
    mood: '😊',
    user_id: 'user-123',
    created_at: '2024-01-28T10:00:00Z',
    is_analyzed: false
  }
};

// 2. 调用 Ollama AI
const aiResponse = await fetch('http://localhost:11434/api/chat', {
  method: 'POST',
  body: JSON.stringify({
    model: 'qwen2.5:7b',
    messages: [
      { role: 'system', content: systemPrompt },
      { role: 'user', content: '请分析以下日记内容：\n\n今天完成了一个重要项目...' }
    ]
  })
});

// 3. AI 返回结果
{
  "tags": "成就感, 项目完成, 辛苦付出",
  "summary": "恭喜你完成重要项目！这种通过努力获得的成就感是非常宝贵的。记得适当休息，为下一个挑战储备能量。",
  "score": 0.85
}

// 4. 更新数据库
await supabase
  .from('capsules')
  .update({
    tags: '成就感, 项目完成, 辛苦付出',
    summary: '恭喜你完成重要项目！...',
    sentiment_score: 0.85,
    is_analyzed: true
  })
  .eq('id', 'abc-123');
```

### 4. 前端显示

用户刷新页面后，看到完整的分析结果：

```
┌─────────────────────────────────────────────────┐
│ 😊  今天完成了一个重要项目，虽然过程很辛苦，    │
│     但最终成功了，感觉很有成就感！              │
│                                                 │
│  ┌───────────────────────────────────────────┐ │
│  │ [成就感] [项目完成] [辛苦付出]            │ │
│  │                                           │ │
│  │ 💡 恭喜你完成重要项目！这种通过努力获得   │ │
│  │    的成就感是非常宝贵的。记得适当休息，   │ │
│  │    为下一个挑战储备能量。                 │ │
│  │                                           │ │
│  │ 情感指数: [████████████░░░░] 😊          │ │
│  └───────────────────────────────────────────┘ │
│                                                 │
│  2 hours ago                                    │
└─────────────────────────────────────────────────┘
```

## 🎨 前端界面效果

### 分析完成的记录

```tsx
// 显示 AI 分析结果
{entry.is_analyzed && (
  <div className="mt-3 p-3 bg-gray-50 rounded-lg space-y-2">
    {/* 关键词标签 */}
    <div className="flex flex-wrap gap-2">
      <span className="px-2 py-1 bg-white border rounded text-xs">成就感</span>
      <span className="px-2 py-1 bg-white border rounded text-xs">项目完成</span>
      <span className="px-2 py-1 bg-white border rounded text-xs">辛苦付出</span>
    </div>
    
    {/* 心理建议 */}
    <p className="text-sm text-gray-700 italic">
      💡 恭喜你完成重要项目！这种通过努力获得的成就感是非常宝贵的...
    </p>
    
    {/* 情感分数进度条 */}
    <div className="flex items-center gap-2">
      <span className="text-xs text-gray-500">情感指数:</span>
      <div className="flex-1 h-2 bg-gray-200 rounded-full">
        <div className="h-full bg-green-500" style="width: 92.5%" />
      </div>
      <span className="text-xs">😊</span>
    </div>
  </div>
)}
```

### 分析中的记录

```tsx
// 显示加载状态
{!entry.is_analyzed && (
  <div className="mt-2 flex items-center gap-2 text-xs text-gray-400">
    <div className="animate-spin h-3 w-3 border-2 border-gray-300 border-t-gray-600 rounded-full" />
    <span>AI 分析中...</span>
  </div>
)}
```

## 📊 情感分数说明

情感分数范围：**-1.0 到 1.0**

| 分数范围 | 情感状态 | 颜色 | 表情 |
|---------|---------|------|------|
| 0.3 ~ 1.0 | 积极 | 绿色 | 😊 |
| -0.3 ~ 0.3 | 中性 | 黄色 | 😐 |
| -1.0 ~ -0.3 | 消极 | 红色 | 😔 |

### 示例

```typescript
// 非常积极
sentiment_score: 0.85  // 绿色进度条，92.5% 宽度

// 中性
sentiment_score: 0.1   // 黄色进度条，55% 宽度

// 消极
sentiment_score: -0.6  // 红色进度条，20% 宽度
```

## 🔄 实时更新

### 方案 A：轮询（简单）

```typescript
// 每 5 秒刷新一次数据
useEffect(() => {
  const interval = setInterval(() => {
    getCapsules();
  }, 5000);
  
  return () => clearInterval(interval);
}, []);
```

### 方案 B：Supabase Realtime（推荐）

```typescript
useEffect(() => {
  // 订阅 capsules 表的更新
  const subscription = supabase
    .channel('capsules-changes')
    .on(
      'postgres_changes',
      {
        event: 'UPDATE',
        schema: 'public',
        table: 'capsules',
      },
      (payload) => {
        console.log('记录已更新:', payload);
        // 更新本地状态
        setEntries((prev) =>
          prev.map((entry) =>
            entry.id === payload.new.id ? payload.new : entry
          )
        );
      }
    )
    .subscribe();

  return () => {
    subscription.unsubscribe();
  };
}, []);
```

## 🧪 测试场景

### 场景 1：积极情绪

**输入**:
```
内容: "今天天气真好，和朋友们一起去爬山，心情超级棒！"
心情: 😊
```

**预期 AI 输出**:
```json
{
  "tags": "户外活动, 社交, 快乐",
  "summary": "户外活动和社交互动都是提升心情的好方法，继续保持这种积极的生活方式！",
  "score": 0.9
}
```

### 场景 2：消极情绪

**输入**:
```
内容: "今天工作出了很多问题，感觉很沮丧，不知道该怎么办..."
心情: 😢
```

**预期 AI 输出**:
```json
{
  "tags": "工作压力, 沮丧, 困惑",
  "summary": "遇到困难是正常的，建议先休息一下，然后逐个分析问题。必要时可以寻求同事或朋友的帮助。",
  "score": -0.6
}
```

### 场景 3：中性情绪

**输入**:
```
内容: "今天就是普通的一天，上班下班，没什么特别的。"
心情: 😐
```

**预期 AI 输出**:
```json
{
  "tags": "日常, 平淡, 规律",
  "summary": "平淡的日子也是生活的一部分。可以尝试在日常中寻找小确幸，让生活更有趣味。",
  "score": 0.0
}
```

## 📈 数据统计示例

可以基于 AI 分析结果做更多统计：

```typescript
// 计算平均情感分数
const avgScore = entries
  .filter(e => e.is_analyzed)
  .reduce((sum, e) => sum + (e.sentiment_score || 0), 0) / entries.length;

// 统计最常见的关键词
const allTags = entries
  .filter(e => e.tags)
  .flatMap(e => e.tags!.split(',').map(t => t.trim()));

const tagCounts = allTags.reduce((acc, tag) => {
  acc[tag] = (acc[tag] || 0) + 1;
  return acc;
}, {} as Record<string, number>);

// 情感趋势图
const sentimentTrend = entries
  .filter(e => e.is_analyzed)
  .map(e => ({
    date: e.created_at,
    score: e.sentiment_score
  }));
```

## 🎯 最佳实践

### 1. 错误处理

```typescript
// 在 getCapsules 中添加错误处理
const getCapsules = async () => {
  try {
    const { data, error } = await supabase
      .from('capsules')
      .select('*')
      .order('created_at', { ascending: false });

    if (error) throw error;
    setEntries(data || []);
  } catch (error) {
    console.error('获取数据失败:', error);
    // 显示友好的错误提示
    toast.error('加载失败，请刷新页面重试');
  }
};
```

### 2. 加载状态

```typescript
const [isLoading, setIsLoading] = useState(true);

const getCapsules = async () => {
  setIsLoading(true);
  try {
    // ... 获取数据
  } finally {
    setIsLoading(false);
  }
};
```

### 3. 性能优化

```typescript
// 使用 React.memo 避免不必要的重渲染
const MoodEntryCard = React.memo(({ entry }: { entry: MoodEntry }) => {
  // ... 渲染逻辑
});
```

## 🔐 安全注意事项

1. **Service Role Key 保护**
   - 只在 Edge Function 中使用
   - 不要暴露给客户端
   - 使用环境变量管理

2. **RLS 策略**
   ```sql
   -- 用户只能查看自己的记录
   CREATE POLICY "Users can view own capsules"
   ON capsules FOR SELECT
   USING (auth.uid() = user_id);
   ```

3. **输入验证**
   ```typescript
   // 在提交前验证内容
   if (content.length > 1000) {
     alert('内容不能超过 1000 字');
     return;
   }
   ```

## 📚 相关资源

- [Supabase Realtime 文档](https://supabase.com/docs/guides/realtime)
- [Ollama API 文档](https://github.com/ollama/ollama/blob/main/docs/api.md)
- [React Hooks 最佳实践](https://react.dev/reference/react)
