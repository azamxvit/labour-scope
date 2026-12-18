"""Read-only endpoints behind the skill card and the specialty pickers.

The three figures on the card are counted here, never stored — so every number on
stage can be traced back to the vacancy or mentor review it came from.
"""

import logging
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy import distinct, func
from sqlalchemy.orm import Session

from app.database import get_db
from app.models.db_models import (
    Module,
    ModuleChange,
    Skill,
    SkillAlias,
    SkillMention,
    Specialty,
    Vacancy,
)
from app.schemas.schemas import SkillCard, SkillSummary, SpecialtyResponse

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/api", tags=["skills"])


def count_total_vacancies(db: Session, specialty_code: str) -> int:
    """Every vacancy for the specialty, duplicates excluded."""
    return (
        db.query(func.count(Vacancy.id))
        .filter(Vacancy.specialty_code == specialty_code, Vacancy.is_duplicate.is_(False))
        .scalar()
        or 0
    )


def count_vacancies_with_skill(db: Session, skill_id: int) -> int:
    return (
        db.query(func.count(distinct(SkillMention.vacancy_id)))
        .filter(SkillMention.skill_id == skill_id, SkillMention.source_type == "vacancy")
        .scalar()
        or 0
    )


def count_distinct_employers(db: Session, skill_id: int) -> int:
    """Distinct employers across both vacancies and mentor reviews."""
    return (
        db.query(func.count(distinct(SkillMention.employer)))
        .filter(SkillMention.skill_id == skill_id)
        .scalar()
        or 0
    )


def build_skill_card(db: Session, skill: Skill) -> dict:
    specialty = db.get(Specialty, skill.specialty_code)
    change = (
        db.query(ModuleChange, Module)
        .join(Module, Module.id == ModuleChange.module_id)
        .filter(ModuleChange.skill_id == skill.id)
        .first()
    )
    if change is None or skill.check_task is None:
        # The card is meaningless without a proposed edit and a way to verify it,
        # and the mobile client parses both unconditionally.
        raise HTTPException(
            status_code=409,
            detail=f"Skill {skill.id} has no module change or check task yet",
        )

    module_change, module = change
    mentions = (
        db.query(SkillMention)
        .filter(SkillMention.skill_id == skill.id)
        .order_by(SkillMention.occurred_on.desc())
        .all()
    )

    return {
        "id": skill.id,
        "name": skill.name,
        "aliases": [a.text for a in skill.aliases],
        "specialty": {"code": specialty.code, "title": specialty.title},
        "region": specialty.region,
        "employer_count": count_distinct_employers(db, skill.id),
        "vacancy_count": count_vacancies_with_skill(db, skill.id),
        "total_vacancies": count_total_vacancies(db, skill.specialty_code),
        "sources": [
            {
                "employer": m.employer,
                "type": m.source_type,
                "quote": m.quote,
                "date": m.occurred_on,
            }
            for m in mentions
            if m.occurred_on is not None
        ],
        "module_change": {
            "module_code": module.code,
            "module_title": module.title,
            "current_outcome": module.current_outcome,
            "proposed_outcome": module_change.proposed_outcome,
            "hours": module_change.hours,
        },
        "check_task": {
            "title": skill.check_task.title,
            "description": skill.check_task.description,
            "criteria": list(skill.check_task.criteria or []),
        },
    }


@router.get("/specialties", response_model=list[SpecialtyResponse])
def list_specialties(db: Session = Depends(get_db)):
    return db.query(Specialty).order_by(Specialty.code).all()


@router.get("/skills", response_model=list[SkillSummary])
def list_skills(
    specialty_code: Optional[str] = Query(None),
    db: Session = Depends(get_db),
):
    """Canonical skill names — fills the suggestion chips in the mentor form."""
    query = db.query(Skill)
    if specialty_code:
        query = query.filter(Skill.specialty_code == specialty_code)
    return query.order_by(Skill.is_priority.desc(), Skill.name).all()


# Declared before /skills/{skill_id} on purpose — otherwise "priority" is parsed
# as an int id and the request 422s.
@router.get("/skills/priority", response_model=SkillCard)
def get_priority_skill(
    specialty_code: Optional[str] = Query(None),
    db: Session = Depends(get_db),
):
    query = db.query(Skill).filter(Skill.is_priority.is_(True))
    if specialty_code:
        query = query.filter(Skill.specialty_code == specialty_code)

    skill = query.first()
    if skill is None:
        raise HTTPException(status_code=404, detail="No priority skill found")
    return build_skill_card(db, skill)


@router.get("/skills/{skill_id}", response_model=SkillCard)
def get_skill(skill_id: int, db: Session = Depends(get_db)):
    skill = db.get(Skill, skill_id)
    if skill is None:
        raise HTTPException(status_code=404, detail="Skill not found")
    return build_skill_card(db, skill)
