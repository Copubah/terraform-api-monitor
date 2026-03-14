import httpx
import strawberry
from fastapi import FastAPI
from strawberry.fastapi import GraphQLRouter

app = FastAPI(title="API Monitor", version="1.0.0")

# ── REST: root health check ──────────────────────────────────────────────────
@app.get("/")
def root():
    return {
        "status": "ok",
        "message": "API Monitor is running",
        "endpoints": {
            "health":  "/",
            "check":   "/check",
            "graphql": "/graphql"
        }
    }

# ── REST: external API status check ─────────────────────────────────────────
@app.get("/check")
def check_external_api():
    target = "https://httpbin.org/get"
    try:
        response = httpx.get(target, timeout=5)
        return {
            "target_url":  target,
            "status_code": response.status_code,
            "reachable":   True
        }
    except httpx.RequestError as exc:
        return {
            "target_url":  target,
            "status_code": None,
            "reachable":   False,
            "error":       str(exc)
        }

# ── GraphQL schema ───────────────────────────────────────────────────────────
@strawberry.type
class ApiStatus:
    target_url:  str
    status_code: int
    reachable:   bool

@strawberry.type
class Query:
    @strawberry.field
    def health(self) -> str:
        return "API Monitor is healthy"

    @strawberry.field
    def check_api(self) -> ApiStatus:
        target = "https://httpbin.org/get"
        try:
            response = httpx.get(target, timeout=5)
            return ApiStatus(
                target_url=target,
                status_code=response.status_code,
                reachable=True
            )
        except httpx.RequestError:
            return ApiStatus(
                target_url=target,
                status_code=0,
                reachable=False
            )

schema = strawberry.Schema(query=Query)
graphql_app = GraphQLRouter(schema)
app.include_router(graphql_app, prefix="/graphql")
