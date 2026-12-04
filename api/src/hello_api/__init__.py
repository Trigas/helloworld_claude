"""hello_api: the Python side of helloworld_claude."""


def main() -> None:
    """Run the app on 127.0.0.1:8000 for development (`uv run hello-api`).

    In normal use ./serve.sh starts it on a private Unix socket behind nginx.
    """
    import uvicorn

    uvicorn.run("hello_api.app:app", host="127.0.0.1", port=8000, server_header=False)
