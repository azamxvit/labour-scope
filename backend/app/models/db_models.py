from sqlalchemy import (
    JSON,
    Boolean,
    Column,
    Date,
    DateTime,
    ForeignKey,
    Integer,
    String,
    Text,
    UniqueConstraint,
)
from sqlalchemy.orm import relationship
from sqlalchemy.sql import func
from app.database import Base


class User(Base):
    __tablename__ = "users"

    id = Column(Integer, primary_key=True, index=True)
    email = Column(String(255), unique=True, index=True, nullable=False)
    username = Column(String(100), unique=True, index=True, nullable=False)
    hashed_password = Column(String(255), nullable=False)
    full_name = Column(String(255), nullable=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    updated_at = Column(DateTime(timezone=True), onupdate=func.now())


# ---- Domain: specialty, modules, sources, skills ----
#
# Shapes follow the contract agreed in mobile/README.md. The card's three numbers
# (employer_count / vacancy_count / total_vacancies) are NOT stored — they are
# counted from vacancies and skill_mentions, so every figure can be traced to a
# source on stage.


class Specialty(Base):
    __tablename__ = "specialties"

    # Code is the natural key — the contract addresses specialties by code
    # everywhere (`specialty_code`), and the mobile client never sees an id.
    code = Column(String(20), primary_key=True, index=True)
    title = Column(String(255), nullable=False)
    region = Column(String(120), nullable=False)
    created_at = Column(DateTime(timezone=True), server_default=func.now())

    modules = relationship("Module", back_populates="specialty")
    skills = relationship("Skill", back_populates="specialty")


class Module(Base):
    __tablename__ = "modules"
    __table_args__ = (UniqueConstraint("specialty_code", "code", name="uq_module_per_specialty"),)

    id = Column(Integer, primary_key=True, index=True)
    specialty_code = Column(String(20), ForeignKey("specialties.code"), nullable=False, index=True)
    code = Column(String(30), nullable=False)  # «ПМ 04»
    title = Column(String(255), nullable=False)
    # The outcome as it stands in the current curriculum — `module_change.current_outcome`.
    current_outcome = Column(Text, nullable=False)

    specialty = relationship("Specialty", back_populates="modules")


class Vacancy(Base):
    __tablename__ = "vacancies"

    id = Column(Integer, primary_key=True, index=True)
    specialty_code = Column(String(20), ForeignKey("specialties.code"), nullable=False, index=True)
    employer = Column(String(255), nullable=False, index=True)
    title = Column(String(255), nullable=False)
    raw_text = Column(Text, nullable=False)
    published_on = Column(Date, nullable=True)
    # Same posting re-published on another board: duplicates keep their row so the
    # dedup step stays auditable, but they drop out of every count.
    dedup_key = Column(String(255), nullable=True, index=True)
    is_duplicate = Column(Boolean, nullable=False, default=False, index=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now())


class MentorReview(Base):
    __tablename__ = "mentor_reviews"

    id = Column(Integer, primary_key=True, index=True)
    specialty_code = Column(String(20), ForeignKey("specialties.code"), nullable=False, index=True)
    # Where the mentor works. Required: without it a review cannot enter employer_count.
    organization = Column(String(120), nullable=False, index=True)
    skill_text = Column(String(200), nullable=False)
    comment = Column(Text, nullable=False)
    photo_url = Column(String(500), nullable=True)
    created_by = Column(Integer, ForeignKey("users.id"), nullable=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now())


class Skill(Base):
    __tablename__ = "skills"
    __table_args__ = (UniqueConstraint("specialty_code", "name", name="uq_skill_per_specialty"),)

    id = Column(Integer, primary_key=True, index=True)
    specialty_code = Column(String(20), ForeignKey("specialties.code"), nullable=False, index=True)
    # Canonical wording after the different formulations are merged.
    name = Column(String(200), nullable=False)
    is_priority = Column(Boolean, nullable=False, default=False, index=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now())

    specialty = relationship("Specialty", back_populates="skills")
    aliases = relationship("SkillAlias", back_populates="skill", cascade="all, delete-orphan")
    mentions = relationship("SkillMention", back_populates="skill", cascade="all, delete-orphan")
    module_change = relationship(
        "ModuleChange", back_populates="skill", uselist=False, cascade="all, delete-orphan"
    )
    check_task = relationship(
        "CheckTask", back_populates="skill", uselist=False, cascade="all, delete-orphan"
    )


class SkillAlias(Base):
    """A wording that was merged into the canonical skill — `aliases[]` on the card."""

    __tablename__ = "skill_aliases"

    id = Column(Integer, primary_key=True, index=True)
    skill_id = Column(Integer, ForeignKey("skills.id"), nullable=False, index=True)
    text = Column(String(200), nullable=False)

    skill = relationship("Skill", back_populates="aliases")


class SkillMention(Base):
    """One piece of evidence that an employer asked for a skill — `sources[]`.

    `employer` is denormalized here on purpose: employer_count spans both vacancies
    and mentor reviews, so one query over this table answers it, and the column is
    exactly what `sources[].employer` returns.
    """

    __tablename__ = "skill_mentions"

    id = Column(Integer, primary_key=True, index=True)
    skill_id = Column(Integer, ForeignKey("skills.id"), nullable=False, index=True)
    source_type = Column(String(20), nullable=False, index=True)  # vacancy | mentor_review
    vacancy_id = Column(Integer, ForeignKey("vacancies.id"), nullable=True, index=True)
    mentor_review_id = Column(Integer, ForeignKey("mentor_reviews.id"), nullable=True, index=True)
    employer = Column(String(255), nullable=False, index=True)
    quote = Column(Text, nullable=False)
    occurred_on = Column(Date, nullable=True)

    skill = relationship("Skill", back_populates="mentions")
    vacancy = relationship("Vacancy")
    mentor_review = relationship("MentorReview")


class ModuleChange(Base):
    """The proposed edit to a module — `module_change` on the card."""

    __tablename__ = "module_changes"

    id = Column(Integer, primary_key=True, index=True)
    skill_id = Column(Integer, ForeignKey("skills.id"), unique=True, nullable=False, index=True)
    module_id = Column(Integer, ForeignKey("modules.id"), nullable=False, index=True)
    proposed_outcome = Column(Text, nullable=False)
    hours = Column(Integer, nullable=False, default=0)

    skill = relationship("Skill", back_populates="module_change")
    module = relationship("Module")


class CheckTask(Base):
    """How to verify the student actually acquired the skill — `check_task`."""

    __tablename__ = "check_tasks"

    id = Column(Integer, primary_key=True, index=True)
    skill_id = Column(Integer, ForeignKey("skills.id"), unique=True, nullable=False, index=True)
    title = Column(String(255), nullable=False)
    description = Column(Text, nullable=False)
    criteria = Column(JSON, nullable=False, default=list)

    skill = relationship("Skill", back_populates="check_task")
