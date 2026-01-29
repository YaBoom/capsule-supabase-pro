// Deno Edge Function: analyze-capsule
// 用于分析情绪胶囊内容并更新数据库

// Type declaration for Deno global
declare const Deno: {
    env: {
        get(key: string): string | undefined;
    };
};

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.39.3";

// CORS headers
const corsHeaders = {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

interface WebhookPayload {
    type: 'INSERT' | 'UPDATE' | 'DELETE';
    table: string;
    record: {
        id: string;
        content: string;
        mood: string;
        user_id: string;
        created_at: string;
        is_analyzed?: boolean;
        ai_tags?: string;
        ai_summary?: string;
        ai_sentiment_score?: number;
    };
    schema: string;
    old_record: null | Record<string, unknown>;
}

interface AIResponse {
    tags: string;
    summary: string;
    score: number;
}

serve(async (req) => {
    // Handle CORS preflight requests
    if (req.method === 'OPTIONS') {
        return new Response('ok', { headers: corsHeaders });
    }

    try {
        // 1. 解析 Webhook 数据
        const payload: WebhookPayload = await req.json();
        console.log('收到 Webhook 数据:', payload);

        const { record } = payload;

        // 2. 检查 content 是否为空
        if (!record.content || record.content.trim() === '') {
            console.log('内容为空，跳过分析');
            return new Response(
                JSON.stringify({ message: '内容为空，跳过分析' }),
                {
                    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
                    status: 200
                }
            );
        }

        // 检查是否已经分析过
        if (record.is_analyzed) {
            console.log('该记录已分析过，跳过');
            return new Response(
                JSON.stringify({ message: '该记录已分析过' }),
                {
                    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
                    status: 200
                }
            );
        }

        // 3. 调用阿里云通义千问 API 进行分析
        console.log('开始调用通义千问 API 分析内容...');

        // 获取 API Key
        const dashscopeApiKey = Deno.env.get('DASHSCOPE_API_KEY');
        if (!dashscopeApiKey) {
            throw new Error('缺少 DASHSCOPE_API_KEY 环境变量');
        }

        const systemPrompt = `你是一位专业的心理咨询师。请分析用户的日记，提取3个关键词（用中文逗号分隔的字符串），给出一个心理学建议总结，并计算情感分数（-1为极度消极，1为极度积极）。

返回纯 JSON 格式，不要包含任何其他文字：
{
  "tags": "关键词1, 关键词2, 关键词3",
  "summary": "你的总结",
  "score": 0.8
}

注意：
- tags 必须是字符串类型，用中文逗号分隔
- summary 应该简洁有力，50字以内
- score 必须是 -1 到 1 之间的数字`;

        // 调用阿里云通义千问 API（OpenAI 兼容格式）
        const qwenResponse = await fetch('https://dashscope.aliyuncs.com/compatible-mode/v1/chat/completions', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
                'Authorization': `Bearer ${dashscopeApiKey}`,
            },
            body: JSON.stringify({
                model: 'qwen-max',
                messages: [
                    {
                        role: 'system',
                        content: systemPrompt,
                    },
                    {
                        role: 'user',
                        content: `请分析以下日记内容：\n\n${record.content}`,
                    },
                ],
                temperature: 0.7,
                response_format: { type: 'json_object' }, // 要求返回 JSON 格式
            }),
        });

        if (!qwenResponse.ok) {
            const errorText = await qwenResponse.text();
            throw new Error(`通义千问 API 调用失败: ${qwenResponse.statusText}, ${errorText}`);
        }

        const qwenData = await qwenResponse.json();
        console.log('通义千问原始响应:', qwenData);

        // 解析 AI 返回的 JSON
        let aiResult: AIResponse;
        try {
            // OpenAI 兼容格式的响应结构
            const messageContent = qwenData.choices?.[0]?.message?.content || '{}';
            aiResult = JSON.parse(messageContent);

            // 验证必需字段
            if (!aiResult.tags || !aiResult.summary || typeof aiResult.score !== 'number') {
                throw new Error('AI 返回的 JSON 格式不正确');
            }

            // 确保 tags 是字符串类型
            if (typeof aiResult.tags !== 'string') {
                aiResult.tags = String(aiResult.tags);
            }

            // 确保 score 在 -1 到 1 之间
            aiResult.score = Math.max(-1, Math.min(1, aiResult.score));

        } catch (parseError) {
            console.error('解析 AI 响应失败:', parseError);
            // 使用默认值
            aiResult = {
                tags: '情绪记录, 日常, 心情',
                summary: '感谢你的分享，继续记录你的情绪变化。',
                score: 0,
            };
        }

        console.log('解析后的 AI 结果:', aiResult);

        // 4. 使用 Supabase Service Role Key 更新数据库
        const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
        const supabaseServiceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;

        if (!supabaseUrl || !supabaseServiceKey) {
            throw new Error('缺少 Supabase 环境变量');
        }

        // 使用 Service Role Key 创建客户端，绕过 RLS
        const supabase = createClient(supabaseUrl, supabaseServiceKey, {
            auth: {
                autoRefreshToken: false,
                persistSession: false,
            },
        });

        // 更新数据库
        const { data: updateData, error: updateError } = await supabase
            .from('capsules')
            .update({
                ai_tags: aiResult.tags,
                ai_summary: aiResult.summary,
                ai_sentiment_score: aiResult.score,
                is_analyzed: true,
            })
            .eq('id', record.id)
            .select();

        if (updateError) {
            console.error('更新数据库失败:', updateError);
            throw updateError;
        }

        console.log('数据库更新成功:', updateData);

        // 5. 返回成功响应
        return new Response(
            JSON.stringify({
                success: true,
                message: '分析完成',
                data: {
                    id: record.id,
                    tags: aiResult.tags,
                    summary: aiResult.summary,
                    sentiment_score: aiResult.score,
                },
            }),
            {
                headers: { ...corsHeaders, 'Content-Type': 'application/json' },
                status: 200,
            }
        );

    } catch (error) {
        console.error('Edge Function 执行错误:', error);

        return new Response(
            JSON.stringify({
                success: false,
                error: error.message || '未知错误',
            }),
            {
                headers: { ...corsHeaders, 'Content-Type': 'application/json' },
                status: 500,
            }
        );
    }
});
