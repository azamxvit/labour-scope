"""Load the demo dataset from app/seed_data.py into the database.

Runs automatically at startup (see app/main.py) and can be invoked by hand:

    python -m app.seed            # seed if the demo specialty is absent
    python -m app.seed --reset    # wipe domain rows and reseed (users are kept)

Idempotent by design: the postgres volume in docker-compose.yml is persistent, so
this runs against a non-empty database on every restart.
"""

import argparse
import logging
from datetime import date

from sqlalchemy.orm import Session

from app.database import Base, SessionLocal, engine
from app.models.db_models import (
    CheckTask,
    MentorReview,
    Module,
    ModuleChange,
    Skill,
    SkillAlias,
    SkillMention,
    Specialty,
    Vacancy,
)
from app import seed_data

logger = logging.getLogger(__name__)

# Delete order is FK-safe: children before parents. Users are deliberately absent —
# wiping the demo must not log the team out mid-rehearsal.
_WIPE_ORDER = (
    SkillMention,
    SkillAlias,
    CheckTask,
    ModuleChange,
    Skill,
    MentorReview,
    Vacancy,
    Module,
    Specialty,
)


def _as_date(value: str | None) -> date | None:
    return date.fromisoformat(value) if value else None


def wipe_demo_data(db: Session) -> None:
    """Remove every domain row, leaving users intact."""
    for model in _WIPE_ORDER:
        db.query(model).delete(synchronize_session=False)
    db.commit()
    logger.info("Domain tables cleared")


def seed_demo_data(db: Session, reset: bool = False) -> bool:
    """Insert the demo dataset. Returns True if rows were written."""
    if reset:
        wipe_demo_data(db)
    elif db.query(Specialty).filter(Specialty.code == seed_data.SPECIALTY["code"]).first():
        logger.info("Demo data already present, skipping")
        return False

    db.add(Specialty(**seed_data.SPECIALTY))
    specialty_code = seed_data.SPECIALTY["code"]
    # Rows below reference the specialty by a literal code rather than a relationship,
    # so make sure it exists before they are inserted.
    db.flush()

    modules: dict[str, Module] = {}
    for row in seed_data.MODULES:
        module = Module(specialty_code=specialty_code, **row)
        db.add(module)
        modules[row["code"]] = module

    skills: dict[str, Skill] = {}
    for row in seed_data.SKILLS:
        skill = Skill(
            specialty_code=specialty_code,
            name=row["name"],
            is_priority=row["is_priority"],
        )
        db.add(skill)
        skills[row["name"]] = skill

        for alias in row["aliases"]:
            db.add(SkillAlias(skill=skill, text=alias))

        db.add(
            ModuleChange(
                skill=skill,
                module=modules[row["module_code"]],
                proposed_outcome=row["proposed_outcome"],
                hours=row["hours"],
            )
        )
        db.add(CheckTask(skill=skill, **row["check_task"]))

    duplicates = 0
    for row in seed_data.VACANCIES:
        vacancy = Vacancy(
            specialty_code=specialty_code,
            employer=row["employer"],
            title=row["title"],
            raw_text=row["raw_text"],
            published_on=_as_date(row.get("published_on")),
            dedup_key=row.get("dedup_key"),
            is_duplicate=row.get("is_duplicate", False),
        )
        db.add(vacancy)
        if vacancy.is_duplicate:
            duplicates += 1
            # A duplicate contributes no evidence — that is the point of marking it.
            continue

        for mention in row["mentions"]:
            db.add(
                SkillMention(
                    skill=skills[mention["skill"]],
                    source_type="vacancy",
                    vacancy=vacancy,
                    employer=row["employer"],
                    quote=mention["quote"],
                    occurred_on=_as_date(row.get("published_on")),
                )
            )

    for row in seed_data.MENTOR_REVIEWS:
        review = MentorReview(
            specialty_code=specialty_code,
            organization=row["organization"],
            skill_text=row["skill_text"],
            comment=row["comment"],
        )
        db.add(review)
        db.add(
            SkillMention(
                skill=skills[row["skill_text"]],
                source_type="mentor_review",
                mentor_review=review,
                employer=row["source_employer"],
                quote=row["quote"],
                occurred_on=_as_date(row.get("occurred_on")),
            )
        )

    db.commit()
    logger.info(
        "Demo data seeded: 1 specialty, %d modules, %d vacancies (%d duplicates), "
        "%d skills, %d mentor reviews",
        len(seed_data.MODULES),
        len(seed_data.VACANCIES),
        duplicates,
        len(seed_data.SKILLS),
        len(seed_data.MENTOR_REVIEWS),
    )
    return True


def run(reset: bool = False) -> None:
    """Entry point used by both the CLI and the startup hook."""
    db = SessionLocal()
    try:
        seed_demo_data(db, reset=reset)
    except Exception as e:
        logger.error(f"Failed to seed demo data: {e}")
        db.rollback()
        raise
    finally:
        db.close()


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO)
    parser = argparse.ArgumentParser(description="Seed SkillScope demo data")
    parser.add_argument(
        "--reset",
        action="store_true",
        help="wipe domain rows (not users) before seeding",
    )
    args = parser.parse_args()

    # Standalone runs cannot assume the API has already created the tables.
    Base.metadata.create_all(bind=engine)
    run(reset=args.reset)
