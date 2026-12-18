import logging
from contextlib import asynccontextmanager

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles

from app.config import settings
from app.database import engine, Base, SessionLocal
from app.models.db_models import User
from app.routers import auth_router, mentor_reviews_router, skills_router
from app.auth.jwt_handler import get_password_hash
from app.seed import run as seed_demo_data

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)


def create_default_admin():
    """Create admin user if it doesn't exist."""
    if not settings.DEMO_ADMIN_PASSWORD:
        return

    db = SessionLocal()
    try:
        existing = db.query(User).filter(User.username == "admin").first()
        if not existing:
            admin = User(
                email="admin@skillscope.local",
                username="admin",
                hashed_password=get_password_hash(settings.DEMO_ADMIN_PASSWORD),
                full_name="Administrator",
            )
            db.add(admin)
            db.commit()
            logger.info("Demo admin user created")
        else:
            logger.info("Admin user already exists")
    except Exception as e:
        logger.error(f"Failed to create admin: {e}")
        db.rollback()
    finally:
        db.close()


@asynccontextmanager
async def lifespan(app: FastAPI):
    logger.info("Creating database tables...")
    Base.metadata.create_all(bind=engine)
    create_default_admin()
    if settings.SEED_DEMO_DATA:
        # Never fatal: a broken fixture must not keep the API from starting.
        try:
            seed_demo_data()
        except Exception as e:
            logger.error(f"Demo data not seeded: {e}")
    yield
    logger.info("Shutting down")


app = FastAPI(
    title="SkillScope API",
    docs_url="/api/docs",
    openapi_url="/api/openapi.json",
    description="Навыки для колледжей — сопоставление требований работодателей с результатами обучения",
    version="0.1.0",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(auth_router.router)
app.include_router(skills_router.router)
app.include_router(mentor_reviews_router.router)

# Photos attached to mentor reviews. check_dir=False: the directory appears on the
# first upload, and a missing one must not stop the API from booting.
app.mount("/media", StaticFiles(directory="media", check_dir=False), name="media")


@app.get("/api/health")
def health():
    return {"status": "ok", "service": "SkillScope"}


@app.get("/api/debug/token")
def debug_token(request: Request):
    auth = request.headers.get("authorization", "MISSING")
    return {
        "authorization_header": auth[:30] + "..." if len(auth) > 30 else auth,
        "has_bearer": auth.startswith("Bearer ") if auth != "MISSING" else False,
    }
