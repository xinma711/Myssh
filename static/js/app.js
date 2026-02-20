/**
 * xm AI Assistant - Frontend Application
 */
(function () {
    "use strict";

    // ─── State ──────────────────────────────────────────────────────────
    let ws = null;
    let currentFilter = "all";

    // ─── DOM Elements ───────────────────────────────────────────────────
    const sidebar = document.getElementById("sidebar");
    const overlay = document.getElementById("overlay");
    const menuBtn = document.getElementById("menuBtn");
    const chatMessages = document.getElementById("chatMessages");
    const chatForm = document.getElementById("chatForm");
    const chatInput = document.getElementById("chatInput");
    const sendBtn = document.getElementById("sendBtn");
    const taskList = document.getElementById("taskList");
    const taskModal = document.getElementById("taskModal");
    const taskForm = document.getElementById("taskForm");
    const newTaskBtn = document.getElementById("newTaskBtn");
    const closeModal = document.getElementById("closeModal");
    const genReportBtn = document.getElementById("genReportBtn");
    const reportList = document.getElementById("reportList");
    const statusDot = document.getElementById("statusDot");
    const statusText = document.getElementById("statusText");
    const navItems = document.querySelectorAll(".nav-item");
    const filterBtns = document.querySelectorAll(".filter-btn");

    // ─── Navigation ─────────────────────────────────────────────────────
    navItems.forEach((item) => {
        item.addEventListener("click", () => {
            const view = item.dataset.view;
            navItems.forEach((n) => n.classList.remove("active"));
            item.classList.add("active");
            document.querySelectorAll(".view").forEach((v) => v.classList.remove("active"));
            document.getElementById("view-" + view).classList.add("active");
            closeSidebar();

            if (view === "tasks") loadTasks();
            if (view === "reports") loadReports();
        });
    });

    // ─── Mobile Sidebar ─────────────────────────────────────────────────
    menuBtn.addEventListener("click", () => {
        sidebar.classList.add("open");
        overlay.classList.add("show");
    });

    function closeSidebar() {
        sidebar.classList.remove("open");
        overlay.classList.remove("show");
    }

    overlay.addEventListener("click", closeSidebar);

    // ─── Chat ───────────────────────────────────────────────────────────
    chatForm.addEventListener("submit", async (e) => {
        e.preventDefault();
        const message = chatInput.value.trim();
        if (!message) return;

        appendMessage("user", message);
        chatInput.value = "";
        chatInput.style.height = "auto";
        sendBtn.disabled = true;

        try {
            const resp = await fetch("/api/chat", {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify({ message }),
            });
            const data = await resp.json();
            appendMessage("assistant", data.reply);

            if (data.actions && data.actions.length > 0) {
                const results = data.actions[0].results;
                if (results && results.length > 0) {
                    appendMessage("assistant", "[ " + results.join(" | ") + " ]");
                }
            }
        } catch (err) {
            appendMessage("assistant", "连接失败，请检查服务器状态。");
        } finally {
            sendBtn.disabled = false;
        }
    });

    // Auto-resize textarea
    chatInput.addEventListener("input", () => {
        chatInput.style.height = "auto";
        chatInput.style.height = Math.min(chatInput.scrollHeight, 120) + "px";
    });

    // Enter to send, Shift+Enter for newline
    chatInput.addEventListener("keydown", (e) => {
        if (e.key === "Enter" && !e.shiftKey) {
            e.preventDefault();
            chatForm.dispatchEvent(new Event("submit"));
        }
    });

    function appendMessage(role, content) {
        const div = document.createElement("div");
        div.className = "message " + role;
        div.innerHTML = `
            <div class="message-avatar">${role === "assistant" ? "xm" : "Me"}</div>
            <div class="message-content"><p>${escapeHtml(content)}</p></div>
        `;
        chatMessages.appendChild(div);
        chatMessages.scrollTop = chatMessages.scrollHeight;
    }

    function escapeHtml(text) {
        const map = { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#039;" };
        return text.replace(/[&<>"']/g, (m) => map[m]).replace(/\n/g, "<br>");
    }

    // ─── Tasks ──────────────────────────────────────────────────────────
    filterBtns.forEach((btn) => {
        btn.addEventListener("click", () => {
            filterBtns.forEach((b) => b.classList.remove("active"));
            btn.classList.add("active");
            currentFilter = btn.dataset.filter;
            loadTasks();
        });
    });

    async function loadTasks() {
        try {
            let url = "/api/tasks";
            if (currentFilter !== "all") url += "?status=" + currentFilter;
            const resp = await fetch(url);
            const tasks = await resp.json();
            renderTasks(tasks);
        } catch (err) {
            taskList.innerHTML = '<div class="empty-state">加载失败</div>';
        }
    }

    function renderTasks(tasks) {
        if (!tasks.length) {
            taskList.innerHTML = '<div class="empty-state">暂无任务</div>';
            return;
        }

        taskList.innerHTML = tasks.map((t) => `
            <div class="task-card" data-id="${t.id}">
                <div class="task-card-header">
                    <span class="task-title">${escapeHtml(t.title)}</span>
                    <span class="task-badge badge-${t.status}">${statusLabel(t.status)}</span>
                </div>
                ${t.description ? `<div class="task-desc">${escapeHtml(t.description)}</div>` : ""}
                ${t.result ? `<div class="task-desc">结果: ${escapeHtml(t.result)}</div>` : ""}
                <div class="task-meta">
                    <span class="priority-tag priority-${t.priority}">${priorityLabel(t.priority)}</span>
                    <span>${formatTime(t.created_at)}</span>
                </div>
                <div class="task-actions">
                    ${t.status === "pending" ? `<button class="task-action-btn" onclick="updateTaskStatus(${t.id},'in_progress')">开始</button>` : ""}
                    ${t.status === "in_progress" ? `<button class="task-action-btn" onclick="updateTaskStatus(${t.id},'completed')">完成</button>` : ""}
                    <button class="task-action-btn danger" onclick="deleteTask(${t.id})">删除</button>
                </div>
            </div>
        `).join("");
    }

    function statusLabel(s) {
        const map = { pending: "待处理", in_progress: "进行中", completed: "已完成", failed: "失败", cancelled: "已取消" };
        return map[s] || s;
    }

    function priorityLabel(p) {
        const map = { urgent: "紧急", high: "高", medium: "中", low: "低" };
        return map[p] || p;
    }

    function formatTime(iso) {
        const d = new Date(iso);
        return d.toLocaleDateString("zh-CN") + " " + d.toLocaleTimeString("zh-CN", { hour: "2-digit", minute: "2-digit" });
    }

    // Global task actions
    window.updateTaskStatus = async function (id, status) {
        try {
            await fetch("/api/tasks/" + id, {
                method: "PATCH",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify({ status }),
            });
            loadTasks();
        } catch (err) {
            alert("操作失败");
        }
    };

    window.deleteTask = async function (id) {
        if (!confirm("确认删除此任务？")) return;
        try {
            await fetch("/api/tasks/" + id, { method: "DELETE" });
            loadTasks();
        } catch (err) {
            alert("删除失败");
        }
    };

    // New Task Modal
    newTaskBtn.addEventListener("click", () => taskModal.classList.add("show"));
    closeModal.addEventListener("click", () => taskModal.classList.remove("show"));
    taskModal.addEventListener("click", (e) => {
        if (e.target === taskModal) taskModal.classList.remove("show");
    });

    taskForm.addEventListener("submit", async (e) => {
        e.preventDefault();
        const data = {
            title: document.getElementById("taskTitle").value.trim(),
            description: document.getElementById("taskDesc").value.trim(),
            priority: document.getElementById("taskPriority").value,
        };
        if (!data.title) return;

        try {
            await fetch("/api/tasks", {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify(data),
            });
            taskModal.classList.remove("show");
            taskForm.reset();
            loadTasks();
        } catch (err) {
            alert("创建失败");
        }
    });

    // ─── Reports ────────────────────────────────────────────────────────
    async function loadReports() {
        try {
            const resp = await fetch("/api/reports");
            const reports = await resp.json();
            renderReports(reports);
        } catch (err) {
            reportList.innerHTML = '<div class="empty-state">加载失败</div>';
        }
    }

    function renderReports(reports) {
        if (!reports.length) {
            reportList.innerHTML = '<div class="empty-state">暂无汇报记录</div>';
            return;
        }

        reportList.innerHTML = reports.map((r) => `
            <div class="report-card">
                <div class="report-time">${formatTime(r.created_at)}</div>
                <div class="report-body">${escapeHtml(r.content)}</div>
            </div>
        `).join("");
    }

    genReportBtn.addEventListener("click", async () => {
        genReportBtn.disabled = true;
        genReportBtn.textContent = "生成中...";
        try {
            const resp = await fetch("/api/chat", {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify({ message: "请汇报当前所有任务的进展状态" }),
            });
            const data = await resp.json();
            loadReports();
            // Also switch to chat to see the report
        } catch (err) {
            alert("生成汇报失败");
        } finally {
            genReportBtn.disabled = false;
            genReportBtn.textContent = "生成汇报";
        }
    });

    // ─── WebSocket ──────────────────────────────────────────────────────
    function connectWebSocket() {
        const protocol = location.protocol === "https:" ? "wss:" : "ws:";
        ws = new WebSocket(protocol + "//" + location.host + "/ws");

        ws.onopen = () => {
            statusDot.className = "status-dot connected";
            statusText.textContent = "已连接";
        };

        ws.onmessage = (event) => {
            try {
                const data = JSON.parse(event.data);
                if (data.type === "message" && data.role === "assistant") {
                    // Messages from other devices will show here
                    // Avoid duplicating messages we already appended
                }
                if (data.type === "report") {
                    // Notify user about new report
                    const navReports = document.querySelector('[data-view="reports"]');
                    navReports.style.color = "var(--accent)";
                    setTimeout(() => { navReports.style.color = ""; }, 3000);
                }
            } catch (err) {
                // ignore
            }
        };

        ws.onclose = () => {
            statusDot.className = "status-dot disconnected";
            statusText.textContent = "已断开";
            // Reconnect after 3 seconds
            setTimeout(connectWebSocket, 3000);
        };

        ws.onerror = () => {
            statusDot.className = "status-dot disconnected";
            statusText.textContent = "连接失败";
        };
    }

    // ─── Init ───────────────────────────────────────────────────────────
    connectWebSocket();
    // Load chat history
    fetch("/api/messages")
        .then((r) => r.json())
        .then((messages) => {
            messages.forEach((m) => appendMessage(m.role, m.content));
        })
        .catch(() => {});
})();
