'use client';

import { useState, useEffect } from 'react';
import { Send, Trash2, LogOut } from 'lucide-react';
import { createClient } from '@/lib/supabase';
import { useRouter } from 'next/navigation';
import type { User } from '@supabase/supabase-js';

interface MoodEntry {
  id: string;
  content: string;
  mood: string;
  created_at: string;
  // AI 分析字段
  is_analyzed?: boolean;
  ai_tags?: string;
  ai_summary?: string;
  ai_sentiment_score?: number;
}

interface DashboardProps {
  user: User;
}

const MOODS = ['😊', '😢', '😡', '😴', '🤔'];

export default function Dashboard({ user }: DashboardProps) {
  const [content, setContent] = useState('');
  const [selectedMood, setSelectedMood] = useState('');
  const [entries, setEntries] = useState<MoodEntry[]>([]);
  const [loading, setLoading] = useState(false);
  const supabase = createClient();
  const router = useRouter();

  // 加载数据并设置实时订阅（仅监听 UPDATE 事件）
  useEffect(() => {
    getCapsules();

    // 设置 Supabase Realtime 订阅 - 只监听 UPDATE 事件
    // 用于实时更新后台触发器修改的 AI 分析结果
    const channel = supabase
      .channel('capsules-ai-updates')
      .on(
        'postgres_changes',
        {
          event: 'UPDATE', // 只监听更新事件（后台触发器会更新 is_analyzed 等字段）
          schema: 'public',
          table: 'capsules',
          filter: `user_id=eq.${user.id}`, // 只监听当前用户的数据
        },
        (payload) => {
          console.log('🔔 AI 分析结果更新:', payload);
          console.log('📝 更新的数据:', payload.new);

          // 更新记录：替换现有记录以显示最新的 AI 分析结果
          setEntries((prev) =>
            prev.map((entry) =>
              entry.id === payload.new.id ? (payload.new as MoodEntry) : entry
            )
          );
        }
      )
      .subscribe((status) => {
        console.log('📡 Realtime 订阅状态:', status);
        if (status === 'SUBSCRIBED') {
          console.log('✅ Realtime 订阅成功，正在监听 capsules 表的 UPDATE 事件');
        } else if (status === 'CHANNEL_ERROR') {
          console.error('❌ Realtime 订阅失败，请检查 Supabase 项目设置');
        } else if (status === 'TIMED_OUT') {
          console.error('⏱️ Realtime 订阅超时');
        }
      });

    // 清理订阅
    return () => {
      console.log('🔌 清理 Realtime 订阅');
      supabase.removeChannel(channel);
    };
  }, [user.id]);

  const handleLogout = async () => {
    await supabase.auth.signOut();
    router.push('/login');
    router.refresh();
  };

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
    }
  };

  const handleSubmit = async () => {
    if (!content.trim() || !selectedMood) return;

    setLoading(true);
    try {
      const { error } = await supabase.from('capsules').insert({
        user_id: user.id,
        content: content.trim(),
        mood: selectedMood,
      });

      if (error) throw error;

      // 刷新数据列表
      await getCapsules();
      setContent('');
      setSelectedMood('');
    } catch (error) {
      console.error('提交失败:', error);
      alert('提交失败，请重试');
    } finally {
      setLoading(false);
    }
  };

  const handleDelete = async (id: string) => {
    try {
      const { error } = await supabase.from('capsules').delete().eq('id', id);

      if (error) throw error;

      // 刷新数据列表
      await getCapsules();
    } catch (error) {
      console.error('删除失败:', error);
      alert('删除失败，请重试');
    }
  };

  const getRelativeTime = (dateString: string) => {
    const date = new Date(dateString);
    const now = new Date();
    const diff = Math.floor((now.getTime() - date.getTime()) / 1000);

    if (diff < 60) return 'just now';
    if (diff < 3600) return `${Math.floor(diff / 60)} minutes ago`;
    if (diff < 86400) return `${Math.floor(diff / 3600)} hours ago`;
    return `${Math.floor(diff / 86400)} days ago`;
  };

  return (
    <div className="max-w-7xl mx-auto p-6 min-h-screen">
      <div className="flex items-center justify-between mb-8">
        <h1 className="text-3xl font-light text-gray-900">情绪胶囊</h1>
        <div className="flex items-center gap-4">
          <span className="text-sm text-gray-600">{user.email}</span>
          <button
            onClick={handleLogout}
            className="flex items-center gap-2 text-gray-600 hover:text-gray-900 transition-colors"
            title="退出登录"
          >
            <LogOut size={18} />
          </button>
        </div>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        {/* 左侧：输入区域 */}
        <div className="bg-white rounded-lg shadow-sm p-6 h-fit">
          <h2 className="text-lg font-medium text-gray-900 mb-4">记录此刻</h2>

          <textarea
            value={content}
            onChange={(e) => setContent(e.target.value)}
            placeholder="写下你的想法..."
            className="w-full h-32 p-3 border border-gray-200 rounded-lg resize-none focus:outline-none focus:ring-2 focus:ring-gray-400 text-gray-900 placeholder-gray-400"
          />

          <div className="mt-4">
            <p className="text-sm text-gray-600 mb-3">选择心情</p>
            <div className="flex gap-3">
              {MOODS.map((mood) => (
                <button
                  key={mood}
                  onClick={() => setSelectedMood(mood)}
                  className={`text-3xl p-3 rounded-lg transition-all ${selectedMood === mood
                    ? 'bg-gray-900 scale-110'
                    : 'bg-gray-100 hover:bg-gray-200'
                    }`}
                >
                  {mood}
                </button>
              ))}
            </div>
          </div>

          <button
            onClick={handleSubmit}
            disabled={!content.trim() || !selectedMood || loading}
            className="mt-6 w-full bg-gray-900 text-white py-3 rounded-lg flex items-center justify-center gap-2 hover:bg-gray-800 disabled:bg-gray-300 disabled:cursor-not-allowed transition-colors"
          >
            <Send size={18} />
            <span>{loading ? '提交中...' : '提交'}</span>
          </button>
        </div>

        {/* 右侧：时间轴列表 */}
        <div className="bg-white rounded-lg shadow-sm p-6">
          <h2 className="text-lg font-medium text-gray-900 mb-4">历史记录</h2>

          <div className="space-y-4 max-h-[600px] overflow-y-auto">
            {entries.length === 0 ? (
              <p className="text-gray-400 text-center py-8">暂无记录</p>
            ) : (
              entries.map((entry) => (
                <div
                  key={entry.id}
                  className="border border-gray-200 rounded-lg p-4 hover:shadow-md transition-shadow group"
                >
                  <div className="flex items-start gap-3">
                    <span className="text-2xl">{entry.mood}</span>
                    <div className="flex-1">
                      <p className="text-gray-900 mb-2">{entry.content}</p>

                      {/* AI 分析结果 */}
                      {entry.is_analyzed && (
                        <div className="mt-3 p-3 bg-gray-50 rounded-lg space-y-2">
                          {/* 关键词标签 */}
                          {entry.ai_tags && (
                            <div className="flex flex-wrap gap-2">
                              {entry.ai_tags.split(',').map((tag, idx) => (
                                <span
                                  key={idx}
                                  className="px-2 py-1 bg-white border border-gray-200 rounded text-xs text-gray-600"
                                >
                                  {tag.trim()}
                                </span>
                              ))}
                            </div>
                          )}

                          {/* 心理建议 */}
                          {entry.ai_summary && (
                            <p className="text-sm text-gray-700 italic">
                              💡 {entry.ai_summary}
                            </p>
                          )}

                          {/* 情感分数 */}
                          {entry.ai_sentiment_score !== undefined && (
                            <div className="flex items-center gap-2">
                              <span className="text-xs text-gray-500">情感指数:</span>
                              <div className="flex-1 h-2 bg-gray-200 rounded-full overflow-hidden">
                                <div
                                  className={`h-full transition-all ${entry.ai_sentiment_score > 0.3
                                    ? 'bg-green-500'
                                    : entry.ai_sentiment_score < -0.3
                                      ? 'bg-red-500'
                                      : 'bg-yellow-500'
                                    }`}
                                  style={{
                                    width: `${((entry.ai_sentiment_score + 1) / 2) * 100}%`,
                                  }}
                                />
                              </div>
                              <span className="text-xs text-gray-600 font-medium">
                                {entry.ai_sentiment_score > 0 ? '😊' : entry.ai_sentiment_score < 0 ? '😔' : '😐'}
                              </span>
                            </div>
                          )}
                        </div>
                      )}

                      {/* 分析中状态 */}
                      {!entry.is_analyzed && (
                        <div className="mt-2 flex items-center gap-2 text-xs text-gray-400">
                          <div className="animate-spin h-3 w-3 border-2 border-gray-300 border-t-gray-600 rounded-full" />
                          <span>AI 分析中...</span>
                        </div>
                      )}

                      <p className="text-xs text-gray-400 mt-2">
                        {getRelativeTime(entry.created_at)}
                      </p>
                    </div>
                    <button
                      onClick={() => handleDelete(entry.id)}
                      className="opacity-0 group-hover:opacity-100 text-gray-400 hover:text-red-500 transition-all"
                      title="删除"
                    >
                      <Trash2 size={16} />
                    </button>
                  </div>
                </div>
              ))
            )}
          </div>
        </div>
      </div>
    </div>
  );
}
