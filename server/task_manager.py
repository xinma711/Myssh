import logging

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from server.models import Task, TaskStatus, TaskPriority, Message, Report
from server.schemas import TaskCreate, TaskUpdate

logger = logging.getLogger("xm.tasks")


async def create_task(db: AsyncSession, data: TaskCreate) -> Task:
    task = Task(
        title=data.title,
        description=data.description,
        priority=data.priority,
    )
    db.add(task)
    await db.commit()
    await db.refresh(task)
    logger.info("Task created: #%d %s", task.id, task.title)
    return task


async def get_task(db: AsyncSession, task_id: int) -> Task | None:
    return await db.get(Task, task_id)


async def list_tasks(
    db: AsyncSession,
    status: TaskStatus | None = None,
    limit: int = 50,
) -> list[Task]:
    stmt = select(Task).order_by(Task.created_at.desc()).limit(limit)
    if status:
        stmt = stmt.where(Task.status == status)
    result = await db.execute(stmt)
    return list(result.scalars().all())


async def update_task(db: AsyncSession, task_id: int, data: TaskUpdate) -> Task | None:
    task = await db.get(Task, task_id)
    if not task:
        return None
    for field, value in data.model_dump(exclude_unset=True).items():
        setattr(task, field, value)
    await db.commit()
    await db.refresh(task)
    logger.info("Task updated: #%d -> %s", task.id, task.status)
    return task


async def delete_task(db: AsyncSession, task_id: int) -> bool:
    task = await db.get(Task, task_id)
    if not task:
        return False
    await db.delete(task)
    await db.commit()
    return True


async def add_message(
    db: AsyncSession, role: str, content: str, task_id: int | None = None
) -> Message:
    msg = Message(role=role, content=content, task_id=task_id)
    db.add(msg)
    await db.commit()
    await db.refresh(msg)
    return msg


async def get_chat_history(db: AsyncSession, limit: int = 20) -> list[Message]:
    stmt = (
        select(Message)
        .where(Message.task_id.is_(None))
        .order_by(Message.created_at.desc())
        .limit(limit)
    )
    result = await db.execute(stmt)
    messages = list(result.scalars().all())
    messages.reverse()
    return messages


async def save_report(db: AsyncSession, content: str) -> Report:
    report = Report(content=content)
    db.add(report)
    await db.commit()
    await db.refresh(report)
    return report


async def get_reports(db: AsyncSession, limit: int = 10) -> list[Report]:
    stmt = select(Report).order_by(Report.created_at.desc()).limit(limit)
    result = await db.execute(stmt)
    return list(result.scalars().all())


async def get_task_summary(db: AsyncSession) -> str:
    """Build a text summary of all active tasks for AI context."""
    tasks = await list_tasks(db, limit=100)
    if not tasks:
        return "当前没有任何任务。"

    lines = []
    status_groups: dict[str, list[Task]] = {}
    for t in tasks:
        status_groups.setdefault(t.status.value, []).append(t)

    status_labels = {
        "in_progress": "进行中",
        "pending": "待处理",
        "completed": "已完成",
        "failed": "失败",
        "cancelled": "已取消",
    }
    for status_val, label in status_labels.items():
        group = status_groups.get(status_val, [])
        if group:
            lines.append(f"\n【{label}】")
            for t in group:
                pri = {"urgent": "!!!", "high": "!!", "medium": "!", "low": ""}.get(
                    t.priority.value, ""
                )
                lines.append(f"  #{t.id} {pri} {t.title}")
                if t.result:
                    lines.append(f"      结果: {t.result[:100]}")

    return "\n".join(lines)


async def execute_actions(db: AsyncSession, actions: list[dict]) -> list[str]:
    """Execute actions parsed from AI response."""
    results = []
    for act in actions:
        action_type = act.get("action")
        try:
            if action_type == "create_task":
                task = await create_task(
                    db,
                    TaskCreate(
                        title=act.get("title", "未命名任务"),
                        description=act.get("description", ""),
                        priority=TaskPriority(act.get("priority", "medium")),
                    ),
                )
                results.append(f"已创建任务 #{task.id}: {task.title}")

            elif action_type == "update_task":
                update_data = {}
                if "status" in act:
                    update_data["status"] = act["status"]
                if "result" in act:
                    update_data["result"] = act["result"]
                task = await update_task(
                    db, act["task_id"], TaskUpdate(**update_data)
                )
                if task:
                    results.append(f"已更新任务 #{task.id}: {task.status.value}")
                else:
                    results.append(f"任务 #{act['task_id']} 不存在")
            else:
                results.append(f"未知动作: {action_type}")
        except Exception as e:
            logger.error("Action execution failed: %s", e)
            results.append(f"动作执行失败: {e}")

    return results
