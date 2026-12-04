from fastapi.testclient import TestClient

from hello_api.app import MESSAGE, app

client = TestClient(app)


def test_twilight_page_shows_the_message():
    response = client.get("/twilight")
    assert response.status_code == 200
    assert response.headers["content-type"].startswith("text/html")
    assert "Hello World !!! welcome to the twilight zone" in response.text
    assert MESSAGE in response.text


def test_twilight_page_is_never_cached():
    assert client.get("/twilight").headers["cache-control"] == "no-store"


def test_twilight_page_has_no_unfilled_placeholders():
    assert "$" not in client.get("/twilight").text


def test_health():
    assert client.get("/api/health").json() == {"status": "ok"}


def test_no_auto_generated_docs():
    for path in ("/docs", "/redoc", "/openapi.json"):
        assert client.get(path).status_code == 404


def test_only_get_is_allowed():
    assert client.post("/twilight").status_code == 405


def test_health_is_never_cached():
    assert client.get("/api/health").headers["cache-control"] == "no-store"


def test_requests_not_from_nginx_are_rejected():
    # nginx always sends Host: hello-api.internal; anything else is refused.
    assert client.get("/twilight", headers={"Host": "evil.example"}).status_code == 400


def test_the_host_nginx_sends_is_accepted():
    assert client.get("/twilight", headers={"Host": "hello-api.internal"}).status_code == 200
