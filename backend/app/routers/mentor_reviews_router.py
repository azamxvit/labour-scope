"""Intake for mentor-practice reviews submitted from the mobile app.

Accepts multipart/form-data so the optional photo of a vacancy or document can ride
along with the text. Contract: mobile/README.md.
"""

import logging
import uuid
from pathlib import Path
from typing import Optional

from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile, status
from sqlalchemy import func
from sqlalchemy.orm import Session

from app.auth.jwt_handler import get_current_user
from app.database import get_db
from app.models.db_models import MentorReview, Skill, SkillMention, Specialty, User
from app.schemas.schemas import MentorReviewResponse

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/api", tags=["mentor-reviews"])

MEDIA_ROOT = Path("media/reviews")
ALLOWED_PHOTO_TYPES = {"image/jpeg", "image/png"}


def match_canonical_skill(db: Session, specialty_code: str, skill_text: str) -> Optional[Skill]:
    """Resolve free-text wording to a canonical skill.

    Deliberately exact (case-insensitive) against the skill name and its aliases —
    fuzzy matching is the ML normalization step and does not exist yet. The mobile
    form offers suggestion chips precisely so mentors land on a known wording; a
    tapped chip matches here and the employer count moves immediately.

    Case folding happens in Python, not in SQL: SQLite's lower() is ASCII-only and
    silently fails to match Cyrillic, so an SQL-side comparison would make this
    depend on which database is behind it. A specialty has a handful of skills, so
    loading them costs nothing.

    No match is not an error: the review is stored and waits for normalization.
    """
    wanted = skill_text.strip().casefold()
    skills = db.query(Skill).filter(Skill.specialty_code == specialty_code).all()

    # Canonical name wins over an alias.
    for skill in skills:
        if skill.name.strip().casefold() == wanted:
            return skill

    for skill in skills:
        if any(alias.text.strip().casefold() == wanted for alias in skill.aliases):
            return skill

    return None


def _store_photo(photo: UploadFile) -> str:
    if photo.content_type not in ALLOWED_PHOTO_TYPES:
        raise HTTPException(
            status_code=400,
            detail="Photo must be a JPEG or PNG image",
        )

    suffix = ".png" if photo.content_type == "image/png" else ".jpg"
    # Generated name: the client-supplied filename is untrusted and would allow
    # path traversal if used directly.
    name = f"{uuid.uuid4().hex}{suffix}"
    MEDIA_ROOT.mkdir(parents=True, exist_ok=True)
    (MEDIA_ROOT / name).write_bytes(photo.file.read())
    return f"/media/reviews/{name}"


@router.post(
    "/mentor-reviews",
    response_model=MentorReviewResponse,
    status_code=status.HTTP_201_CREATED,
)
def create_mentor_review(
    specialty_code: str = Form(...),
    organization: str = Form(..., min_length=2, max_length=120),
    skill_text: str = Form(..., min_length=3, max_length=200),
    comment: str = Form(..., min_length=10, max_length=1000),
    photo: Optional[UploadFile] = File(None),
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if db.get(Specialty, specialty_code) is None:
        raise HTTPException(status_code=404, detail="Unknown specialty")

    review = MentorReview(
        specialty_code=specialty_code,
        organization=organization.strip(),
        skill_text=skill_text.strip(),
        comment=comment.strip(),
        photo_url=_store_photo(photo) if photo is not None else None,
        created_by=current_user.id,
    )
    db.add(review)
    db.flush()

    skill = match_canonical_skill(db, specialty_code, review.skill_text)
    if skill is not None:
        # This is what makes the review count: employer_count is a DISTINCT over
        # skill_mentions.employer, so a new organization lifts the figure at once.
        db.add(
            SkillMention(
                skill_id=skill.id,
                source_type="mentor_review",
                mentor_review_id=review.id,
                employer=f"Наставник практики, {review.organization}",
                quote=review.comment,
                occurred_on=func.current_date(),
            )
        )
        logger.info(
            "Mentor review %s matched skill '%s' (id=%s)", review.id, skill.name, skill.id
        )
    else:
        logger.info(
            "Mentor review %s stored without a skill match: '%s'", review.id, review.skill_text
        )

    db.commit()
    db.refresh(review)
    return review
