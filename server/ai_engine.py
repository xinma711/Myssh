import json
import logging

import httpx

from server.config import settings

logger = logging.getLogger("xm.ai")

SYSTEM_PROMPT = """你是 xm，一个高效的个人 AI 助理。你的职责：

1. **理解并执行任务**：用户会给你交办各种任务，你需要理解需求并给出执行计划或结果。
2. **管理任务状态**：你可以创建、更新、完成任务。
3. **定期汇报**：主动汇报任务进展。
4. **听从新指令**：随时接受用户的新指令并调整工作。

你的回复应该简洁、专业、直接。用中文回复（除非用户使用其他语言）。

当用户给你下达任务时，你应该：
- 确认理解任务内容
- 给出执行计划
- 开始执行（如果可以立即执行）

当用户要求汇报时，你应该：
- 列出所有进行中的任务及其状态
- 说明已完成的任务
- 提出需要用户决策的事项

你可以通过以下 JSON 动作来管理任务（放在回复末尾，用 ```actions 包裹）：
- {"action": "create_task", "title": "任务标题", "description": "描述", "priority": "high/medium/low"}
- {"action": "update_task", "task_id": 1, "status": "in_progress/completed/failed", "result": "执行结果"}

如果不需要执行动作，不要输出 actions 块。"""


async def chat_with_llm(
    user_message: str,
    history: list[dict] | None = None,
    task_context: str = "",
) -> tuple[str, list[dict]]:
    """Send a message to the LLM and get a response with optional actions."""
    messages = [{"role": "system", "content": SYSTEM_PROMPT}]

    if task_context:
        messages.append(
            {"role": "system", "content": f"当前任务状态概览：\n{task_context}"}
        )

    if history:
        messages.extend(history)

    messages.append({"role": "user", "content": user_message})

    if not settings.llm_api_key:
        return _offline_reply(user_message)

    try:
        async with httpx.AsyncClient(timeout=60.0) as client:
            resp = await client.post(
                f"{settings.llm_base_url}/chat/completions",
                headers={
                    "Authorization": f"Bearer {settings.llm_api_key}",
                    "Content-Type": "application/json",
                },
                json={
                    "model": settings.llm_model,
                    "messages": messages,
                    "temperature": 0.7,
                    "max_tokens": 2000,
                },
            )
            resp.raise_for_status()
            data = resp.json()
            reply_text = data["choices"][0]["message"]["content"]
    except Exception as e:
        logger.error("LLM API call failed: %s", e)
        return _offline_reply(user_message)

    reply, actions = _parse_actions(reply_text)
    return reply, actions


def _offline_reply(user_message: str) -> tuple[str, list[dict]]:
    """Provide a basic reply when no LLM API is configured."""
    msg_lower = user_message.lower()

    if any(kw in msg_lower for kw in ["汇报", "进展", "状态", "report", "status"]):
        return "收到，我来整理当前任务进展并汇报。（离线模式：请配置 LLM API 以获得完整 AI 能力）", []

    if any(kw in msg_lower for kw in ["任务", "做", "帮我", "task", "todo"]):
        # Try to extract a task title
        title = user_message.strip()
        if len(title) > 100:
            title = title[:100]
        return (
            f"收到任务：「{title}」，已记录。（离线模式：请配置 LLM API 以获得 AI 自动执行能力）",
            [{"action": "create_task", "title": title, "description": user_message, "priority": "medium"}],
        )

    return f"你好，我是 xm，你的个人 AI 助理。已收到消息：「{user_message}」。（离线模式：请配置 LLM_API_KEY 以启用完整 AI 能力）", []


def _parse_actions(text: str) -> tuple[str, list[dict]]:
    """Extract action blocks from the LLM reply."""
    actions = []
    reply = text

    # Look for ```actions ... ``` blocks
    import re
    pattern = r"```actions\s*\n(.*?)```"
    matches = re.findall(pattern, text, re.DOTALL)

    if matches:
        # Remove the actions block from the visible reply
        reply = re.sub(pattern, "", text, flags=re.DOTALL).strip()
        for match in matches:
            for line in match.strip().split("\n"):
                line = line.strip()
                if line:
                    try:
                        actions.append(json.loads(line))
                    except json.JSONDecodeError:
                        logger.warning("Failed to parse action: %s", line)

    return reply, actions


async def generate_report(task_summary: str) -> str:
    """Generate a periodic status report."""
    prompt = f"""请根据以下任务状态生成一份简洁的进展汇报：

{task_summary}

汇报要求：
1. 列出各任务当前状态
2. 标注需要关注的事项
3. 提出下一步建议
格式简洁，重点突出。"""

    reply, _ = await chat_with_llm(prompt)
    return reply
