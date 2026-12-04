"""Tiny Python app behind nginx: renders the hidden /twilight page.

nginx is the only way in: it passes /twilight and /api/ here through a
private Unix socket, and handles HTTPS, security headers and rate limits.
"""

import platform
from datetime import datetime
from html import escape
from importlib.resources import files
from string import Template

from fastapi import FastAPI
from fastapi.responses import HTMLResponse

MESSAGE = "Hello World !!! welcome to the twilight zone"

# The page template ships inside the package; values are HTML-escaped.
PAGE = Template(files("hello_api").joinpath("twilight.html").read_text(encoding="utf-8"))

# No auto-generated docs: don't advertise what the app can do.
app = FastAPI(docs_url=None, redoc_url=None, openapi_url=None)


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
    # Dynamic content: never cache it.
    return HTMLResponse(html, headers={"Cache-Control": "no-store"})


@app.get("/api/health")
def health() -> dict[str, str]:
    """Liveness check used by serve.sh status."""
    return {"status": "ok"}
