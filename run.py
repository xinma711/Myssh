#!/usr/bin/env python3
"""xm AI Assistant - Entry Point"""

import uvicorn

from server.config import settings


def main():
    uvicorn.run(
        "server.main:app",
        host=settings.host,
        port=settings.port,
        reload=True,
    )


if __name__ == "__main__":
    main()
