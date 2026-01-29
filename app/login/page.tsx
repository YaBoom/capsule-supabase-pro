'use client';

import { useState, useEffect } from 'react';
import { createClient } from '@/lib/supabase';
import { Mail, ArrowRight } from 'lucide-react';
import { useRouter } from 'next/navigation';

// 在组件外部创建客户端实例
const supabase = createClient();

export default function LoginPage() {
  const [email, setEmail] = useState('');
  const [loading, setLoading] = useState(false);
  const [sent, setSent] = useState(false);
  const [checking, setChecking] = useState(true);
  const router = useRouter();

  // 检查是否已登录
  useEffect(() => {
    const checkUser = async () => {
      try {
        console.log('开始检查用户登录状态...');
        const {
          data: { user },
          error,
        } = await supabase.auth.getUser();

        console.log('用户状态:', user ? '已登录' : '未登录', error);

        if (error) {
          // 如果是找不到会话的错误，说明用户未登录，这是正常的情况，忽略错误继续执行
          const isSessionMissing = error.message.includes('Auth session missing') || error.name === 'AuthSessionMissingError';

          if (!isSessionMissing) {
            console.error('获取用户信息失败:', error);
            setChecking(false);
            return;
          }
          // 如果只是 session missing，则不 return，继续向下执行，user 为 null 会进入 else 分支
        }

        if (user) {
          console.log('用户已登录，跳转到首页');
          router.push('/');
        } else {
          console.log('用户未登录，显示登录表单');
          setChecking(false);
        }
      } catch (err) {
        console.error('检查用户状态异常:', err);
        setChecking(false);
      }
    };
    checkUser();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const handleLogin = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!email.trim()) return;

    setLoading(true);
    try {
      const { error } = await supabase.auth.signInWithOtp({
        email: email.trim(),
        options: {
          emailRedirectTo: `${window.location.origin}/`,
        },
      });

      if (error) throw error;

      setSent(true);
    } catch (error: any) {
      console.error('发送失败:', error);
      alert(error.message || '发送失败，请重试');
    } finally {
      setLoading(false);
    }
  };

  if (checking) {
    return (
      <div className="min-h-screen bg-gray-50 flex items-center justify-center">
        <div className="text-center">
          <div className="inline-block h-8 w-8 animate-spin rounded-full border-4 border-solid border-gray-900 border-r-transparent"></div>
          <p className="mt-4 text-gray-600">检查登录状态...</p>
        </div>
      </div>
    );
  }

  if (sent) {
    return (
      <div className="min-h-screen bg-gray-50 flex items-center justify-center p-6">
        <div className="bg-white rounded-lg shadow-sm p-8 max-w-md w-full text-center">
          <div className="w-16 h-16 bg-gray-900 rounded-full flex items-center justify-center mx-auto mb-4">
            <Mail className="text-white" size={32} />
          </div>
          <h2 className="text-2xl font-light text-gray-900 mb-2">
            查看你的邮箱
          </h2>
          <p className="text-gray-600 mb-6">
            我们已经向 <span className="font-medium">{email}</span> 发送了一个登录链接
          </p>
          <button
            onClick={() => {
              setSent(false);
              setEmail('');
            }}
            className="text-gray-600 hover:text-gray-900 text-sm"
          >
            使用其他邮箱
          </button>
        </div>
      </div>
    );
  }

  return (
    <div className="min-h-screen bg-gray-50 flex items-center justify-center p-6">
      <div className="bg-white rounded-lg shadow-sm p-8 max-w-md w-full">
        <h1 className="text-3xl font-light text-gray-900 mb-2">情绪胶囊</h1>
        <p className="text-gray-600 mb-8">记录你的每一个情绪瞬间</p>

        <form onSubmit={handleLogin}>
          <label className="block text-sm text-gray-700 mb-2">
            邮箱地址
          </label>
          <div className="relative">
            <Mail
              className="absolute left-3 top-1/2 transform -translate-y-1/2 text-gray-400"
              size={20}
            />
            <input
              type="email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              placeholder="your@email.com"
              className="w-full pl-10 pr-4 py-3 border border-gray-200 rounded-lg focus:outline-none focus:ring-2 focus:ring-gray-400 text-gray-900"
              required
            />
          </div>

          <button
            type="submit"
            disabled={loading || !email.trim()}
            className="mt-6 w-full bg-gray-900 text-white py-3 rounded-lg flex items-center justify-center gap-2 hover:bg-gray-800 disabled:bg-gray-300 disabled:cursor-not-allowed transition-colors"
          >
            <span>{loading ? '发送中...' : '发送登录链接'}</span>
            {!loading && <ArrowRight size={18} />}
          </button>
        </form>

        <p className="text-xs text-gray-500 mt-6 text-center">
          我们会向你的邮箱发送一个无需密码的登录链接
        </p>
      </div>
    </div>
  );
}
