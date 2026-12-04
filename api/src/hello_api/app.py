"""Tiny Python app behind nginx: renders the hidden /twilight page.

nginx is the only way in: it passes /twilight and /api/ here through a
private Unix socket, and handles HTTPS, security headers and rate limits.
"""

import platform
from datetime import datetime
from html import escape
from importlib.resources import files
from string import Template

from fastapi import FastAPI, Request
from fastapi.responses import HTMLResponse
from starlette.middleware.trustedhost import TrustedHostMiddleware

MESSAGE = "Hello World !!! welcome to the twilight zone"

# nginx always sends this fixed Host; anything else didn't come through nginx.
# ("testserver" is the name used by the test client.)
ALLOWED_HOSTS = ["hello-api.internal", "testserver"]

# The page template ships inside the package; values are HTML-escaped.
PAGE = Template(files("hello_api").joinpath("twilight.html").read_text(encoding="utf-8"))

# No auto-generated docs: don't advertise what the app can do.
app = FastAPI(docs_url=None, redoc_url=None, openapi_url=None)
app.add_middleware(TrustedHostMiddleware, allowed_hosts=ALLOWED_HOSTS)


@app.middleware("http")
async def never_cache(request: Request, call_next):
    """Everything this app returns is dynamic: browsers must not store it."""
    response = await call_next(request)
    response.headers["Cache-Control"] = "no-store"
    return response


@app.get("/twilight", response_class=HTMLResponse)
def twilight() -> HTMLResponse:
    """The hidden page, rendered fresh on every request."""
    now = datetime.now().astimezone()
    html = PAGE.substitute(
        message=escape(MESSAGE),
        time=escape(now.strftime("%H:%M:%S")),
        date=escape(now.strftime("%A, %d %B %Y")),
        python=escape(platform.python_version()),
    )
    return HTMLResponse(html)


@app.get("/api/health")
def health() -> dict[str, str]:
    """Liveness check used by serve.sh status."""
    return {"status": "ok"}
