import logging

from contextlib import asynccontextmanager

from apscheduler.schedulers.asyncio import AsyncIOScheduler
from fastapi import Depends, FastAPI, WebSocket, WebSocketDisconnect
from fastapi.responses import HTMLResponse
from fastapi.staticfiles import StaticFiles
from fastapi.templating import Jinja2Templates
from starlette.requests import Request
from sqlalchemy.ext.asyncio import AsyncSession

from server.config import settings
from server.database import async_session, get_db, init_db
from server.models import TaskStatus
from server.schemas import (
    ChatRequest,
    ChatResponse,
    TaskCreate,
    TaskOut,
    TaskUpdate,
    MessageOut,
    ReportOut,
)
from server.task_manager import (
    create_task,
    delete_task,
    execute_actions,
    get_chat_history,
    get_reports,
    get_task,
    get_task_summary,
    list_tasks,
    update_task,
    add_message,
)
from server.ai_engine import chat_with_llm
from server.scheduler import periodic_report
from server.websocket import manager

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(name)s] %(levelname)s: %(message)s",
)
logger = logging.getLogger("xm")

scheduler = AsyncIOScheduler()


@asynccontextmanager
async def lifespan(app: FastAPI):
    # Startup
    await init_db()
    logger.info("xm AI Assistant started on %s:%d", settings.host, settings.port)

    if settings.report_interval_minutes > 0:
        scheduler.add_job(
            periodic_report,
            "interval",
            minutes=settings.report_interval_minutes,
            id="periodic_report",
        )
        scheduler.start()
        logger.info(
            "Periodic reporting enabled: every %d minutes",
            settings.report_interval_minutes,
        )

    yield

    # Shutdown
    if scheduler.running:
        scheduler.shutdown(wait=False)
    logger.info("xm AI Assistant stopped")


app = FastAPI(title="xm AI Assistant", version="1.0.0", lifespan=lifespan)

app.mount("/static", StaticFiles(directory="static"), name="static")
templates = Jinja2Templates(directory="templates")


# ─── Pages ───────────────────────────────────────────────────────────────────

@app.get("/", response_class=HTMLResponse)
async def index(request: Request):
    return templates.TemplateResponse("index.html", {"request": request})


# ─── Chat API ────────────────────────────────────────────────────────────────

@app.post("/api/chat", response_model=ChatResponse)
async def chat(req: ChatRequest, db: AsyncSession = Depends(get_db)):
    # Save user message
    await add_message(db, role="user", content=req.message)

    # Build context
    task_summary = await get_task_summary(db)
    history_msgs = await get_chat_history(db, limit=20)
    history = [{"role": m.role, "content": m.content} for m in history_msgs[:-1]]

    # Call AI
    reply, actions = await chat_with_llm(req.message, history, task_summary)

    # Execute any actions
    action_results = []
    if actions:
        action_results = await execute_actions(db, actions)

    # Save assistant reply
    await add_message(db, role="assistant", content=reply)

    # Broadcast via WebSocket
    await manager.broadcast(
        {"type": "message", "role": "assistant", "content": reply}
    )

    return ChatResponse(
        reply=reply,
        actions=[{"results": action_results}] if action_results else [],
    )


# ─── Task CRUD ───────────────────────────────────────────────────────────────

@app.post("/api/tasks", response_model=TaskOut)
async def api_create_task(data: TaskCreate, db: AsyncSession = Depends(get_db)):
    return await create_task(db, data)


@app.get("/api/tasks", response_model=list[TaskOut])
async def api_list_tasks(
    status: TaskStatus | None = None,
    db: AsyncSession = Depends(get_db),
):
    return await list_tasks(db, status=status)


@app.get("/api/tasks/{task_id}", response_model=TaskOut)
async def api_get_task(task_id: int, db: AsyncSession = Depends(get_db)):
    task = await get_task(db, task_id)
    if not task:
        from fastapi import HTTPException
        raise HTTPException(status_code=404, detail="Task not found")
    return task


@app.patch("/api/tasks/{task_id}", response_model=TaskOut)
async def api_update_task(
    task_id: int, data: TaskUpdate, db: AsyncSession = Depends(get_db)
):
    task = await update_task(db, task_id, data)
    if not task:
        from fastapi import HTTPException
        raise HTTPException(status_code=404, detail="Task not found")
    return task


@app.delete("/api/tasks/{task_id}")
async def api_delete_task(task_id: int, db: AsyncSession = Depends(get_db)):
    ok = await delete_task(db, task_id)
    if not ok:
        from fastapi import HTTPException
        raise HTTPException(status_code=404, detail="Task not found")
    return {"ok": True}


# ─── Reports ─────────────────────────────────────────────────────────────────

@app.get("/api/reports", response_model=list[ReportOut])
async def api_list_reports(db: AsyncSession = Depends(get_db)):
    return await get_reports(db)


# ─── Chat History ────────────────────────────────────────────────────────────

@app.get("/api/messages", response_model=list[MessageOut])
async def api_list_messages(db: AsyncSession = Depends(get_db)):
    return await get_chat_history(db, limit=50)


# ─── WebSocket ───────────────────────────────────────────────────────────────

@app.websocket("/ws")
async def websocket_endpoint(websocket: WebSocket):
    await manager.connect(websocket)
    try:
        while True:
            data = await websocket.receive_text()
            # Client can send chat messages via WebSocket too
            import json
            try:
                msg = json.loads(data)
                if msg.get("type") == "chat":
                    async with async_session() as db:
                        await add_message(db, role="user", content=msg["content"])
                        task_summary = await get_task_summary(db)
                        history_msgs = await get_chat_history(db, limit=20)
                        history = [
                            {"role": m.role, "content": m.content}
                            for m in history_msgs[:-1]
                        ]
                        reply, actions = await chat_with_llm(
                            msg["content"], history, task_summary
                        )
                        if actions:
                            await execute_actions(db, actions)
                        await add_message(db, role="assistant", content=reply)
                        await manager.broadcast(
                            {
                                "type": "message",
                                "role": "assistant",
                                "content": reply,
                            }
                        )
            except (json.JSONDecodeError, KeyError):
                pass
    except WebSocketDisconnect:
        manager.disconnect(websocket)


