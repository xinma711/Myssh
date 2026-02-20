# xm - 个人 AI 助理

运行在服务器端的个人 AI 助理，支持手机、平板、电脑多端访问。

## 核心功能

- **对话交互** — 通过自然语言下达任务和指令
- **任务管理** — 创建、跟踪、完成任务，支持优先级
- **定期汇报** — 自动生成任务进展报告
- **多端同步** — WebSocket 实时通信，多设备同步
- **离线模式** — 未配置 LLM API 时仍可进行基本任务管理

## 快速开始

### 1. 安装依赖

```bash
pip install -r requirements.txt
```

### 2. 配置

```bash
cp .env.example .env
# 编辑 .env，填入你的 LLM API Key
```

### 3. 启动

```bash
python run.py
```

访问 `http://your-server-ip:8000`

### Docker 部署

```bash
cp .env.example .env
# 编辑 .env
docker compose up -d
```

## 配置说明

| 环境变量 | 说明 | 默认值 |
|---------|------|--------|
| `LLM_API_KEY` | LLM API 密钥 | (空，离线模式) |
| `LLM_BASE_URL` | API 端点 | `https://api.openai.com/v1` |
| `LLM_MODEL` | 模型名称 | `gpt-4o` |
| `HOST` | 监听地址 | `0.0.0.0` |
| `PORT` | 监听端口 | `8000` |
| `REPORT_INTERVAL_MINUTES` | 自动汇报间隔(分钟) | `30` |

## 技术架构

```
浏览器 (手机/平板/电脑)
    │
    ├── HTTP REST API ──→ FastAPI
    └── WebSocket ──────→ 实时通信
                            │
                   ┌────────┴────────┐
                   │   AI Engine     │
                   │  (LLM 对接)     │
                   ├─────────────────┤
                   │  Task Manager   │
                   │  (任务管理)      │
                   ├─────────────────┤
                   │  Scheduler      │
                   │  (定时汇报)      │
                   └────────┬────────┘
                            │
                       SQLite DB
```

## API 接口

- `POST /api/chat` — 发送消息
- `GET /api/messages` — 获取聊天历史
- `GET/POST /api/tasks` — 查询/创建任务
- `PATCH/DELETE /api/tasks/{id}` — 更新/删除任务
- `GET /api/reports` — 获取汇报列表
- `WebSocket /ws` — 实时通信
