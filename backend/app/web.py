from pathlib import Path

from fastapi import HTTPException
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles

from app.main import app

web_dist = Path(__file__).resolve().parents[1] / "web"
app.mount("/assets", StaticFiles(directory=web_dist / "assets"), name="web-assets")


@app.api_route("/{path:path}", methods=["GET", "HEAD"], include_in_schema=False)
def serve_web_app(path: str):
    if path == "api" or path.startswith("api/"):
        raise HTTPException(status_code=404)
    return FileResponse(web_dist / "index.html", headers={"Cache-Control": "no-cache"})
