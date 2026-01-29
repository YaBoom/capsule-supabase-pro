#!/bin/bash

# 测试 analyze-capsule Edge Function 的脚本

# 颜色定义
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${YELLOW}=== 测试 analyze-capsule Edge Function ===${NC}\n"

# 检查 Ollama 是否运行
echo -e "${YELLOW}1. 检查 Ollama 服务...${NC}"
if curl -s http://localhost:11434/api/tags > /dev/null 2>&1; then
    echo -e "${GREEN}✓ Ollama 服务正在运行${NC}\n"
else
    echo -e "${RED}✗ Ollama 服务未运行，请先启动 Ollama${NC}"
    echo -e "  运行命令: ollama serve\n"
    exit 1
fi

# 检查模型是否存在
echo -e "${YELLOW}2. 检查 qwen2.5:7b 模型...${NC}"
if ollama list | grep -q "qwen2.5:7b"; then
    echo -e "${GREEN}✓ qwen2.5:7b 模型已安装${NC}\n"
else
    echo -e "${RED}✗ qwen2.5:7b 模型未安装${NC}"
    echo -e "  运行命令: ollama pull qwen2.5:7b\n"
    exit 1
fi

# 设置变量
FUNCTION_URL="http://localhost:54321/functions/v1/analyze-capsule"
ANON_KEY="your-anon-key-here"  # 替换为你的 anon key

# 测试数据
TEST_PAYLOAD='{
  "type": "INSERT",
  "table": "capsules",
  "record": {
    "id": "test-'$(date +%s)'",
    "content": "今天心情很好，完成了很多工作，感觉很有成就感。虽然有点累，但是很开心。",
    "mood": "😊",
    "user_id": "test-user-123",
    "created_at": "'$(date -u +%Y-%m-%dT%H:%M:%SZ)'",
    "is_analyzed": false
  },
  "schema": "public",
  "old_record": null
}'

echo -e "${YELLOW}3. 发送测试请求...${NC}"
echo -e "URL: $FUNCTION_URL"
echo -e "Payload:\n$TEST_PAYLOAD\n"

# 发送请求
RESPONSE=$(curl -s -w "\n%{http_code}" --location --request POST "$FUNCTION_URL" \
  --header "Authorization: Bearer $ANON_KEY" \
  --header "Content-Type: application/json" \
  --data "$TEST_PAYLOAD")

# 分离响应体和状态码
HTTP_BODY=$(echo "$RESPONSE" | head -n -1)
HTTP_CODE=$(echo "$RESPONSE" | tail -n 1)

echo -e "${YELLOW}4. 响应结果:${NC}"
echo -e "HTTP Status: $HTTP_CODE"
echo -e "Response Body:"
echo "$HTTP_BODY" | jq '.' 2>/dev/null || echo "$HTTP_BODY"

# 检查状态码
if [ "$HTTP_CODE" -eq 200 ]; then
    echo -e "\n${GREEN}✓ 测试成功！${NC}"
else
    echo -e "\n${RED}✗ 测试失败，HTTP 状态码: $HTTP_CODE${NC}"
    exit 1
fi
