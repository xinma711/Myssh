import logging

from server.database import async_session
from server.task_manager import get_task_summary, save_report
from server.ai_engine import generate_report
from server.websocket import manager

logger = logging.getLogger("xm.scheduler")


async def periodic_report():
    """Generate and broadcast a periodic status report."""
    try:
        async with async_session() as db:
            summary = await get_task_summary(db)
            if summary == "当前没有任何任务。":
                return  # No tasks, skip report

            report_content = await generate_report(summary)
            report = await save_report(db, report_content)
            logger.info("Periodic report #%d generated", report.id)

            # Broadcast to all connected clients
            await manager.broadcast(
                {
                    "type": "report",
                    "content": report_content,
                    "report_id": report.id,
                }
            )
    except Exception as e:
        logger.error("Periodic report failed: %s", e)
