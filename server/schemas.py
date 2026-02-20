import datetime

from pydantic import BaseModel

from server.models import TaskStatus, TaskPriority


# ---------- Task ----------
class TaskCreate(BaseModel):
    title: str
    description: str = ""
    priority: TaskPriority = TaskPriority.medium


class TaskUpdate(BaseModel):
    title: str | None = None
    description: str | None = None
    status: TaskStatus | None = None
    priority: TaskPriority | None = None
    result: str | None = None


class TaskOut(BaseModel):
    id: int
    title: str
    description: str
    status: TaskStatus
    priority: TaskPriority
    result: str
    created_at: datetime.datetime
    updated_at: datetime.datetime

    model_config = {"from_attributes": True}


# ---------- Message ----------
class MessageCreate(BaseModel):
    content: str
    task_id: int | None = None


class MessageOut(BaseModel):
    id: int
    task_id: int | None
    role: str
    content: str
    created_at: datetime.datetime

    model_config = {"from_attributes": True}


# ---------- Report ----------
class ReportOut(BaseModel):
    id: int
    content: str
    created_at: datetime.datetime

    model_config = {"from_attributes": True}


# ---------- Chat ----------
class ChatRequest(BaseModel):
    message: str


class ChatResponse(BaseModel):
    reply: str
    actions: list[dict] = []
