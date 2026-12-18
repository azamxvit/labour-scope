from pydantic import BaseModel, EmailStr
from typing import List, Optional
from datetime import date, datetime


# ---- Auth schemas ----

class UserCreate(BaseModel):
    email: EmailStr
    username: str
    password: str
    full_name: Optional[str] = None


class UserLogin(BaseModel):
    username: str
    password: str


class UserResponse(BaseModel):
    id: int
    email: str
    username: str
    full_name: Optional[str] = None
    created_at: datetime

    class Config:
        from_attributes = True


class PasswordChange(BaseModel):
    old_password: str
    new_password: str


class Token(BaseModel):
    access_token: str
    token_type: str


# ---- Domain schemas ----
#
# Field names match the contract in mobile/README.md exactly — the Flutter client
# parses them directly, so renaming anything here breaks the app.


class SpecialtyResponse(BaseModel):
    code: str
    title: str

    class Config:
        from_attributes = True


class SkillSummary(BaseModel):
    """Lightweight entry for pickers and suggestion chips."""

    id: int
    name: str

    class Config:
        from_attributes = True


class SkillSource(BaseModel):
    employer: str
    type: str  # vacancy | mentor_review
    quote: str
    date: date


class ModuleChangeResponse(BaseModel):
    module_code: str
    module_title: str
    current_outcome: str
    proposed_outcome: str
    hours: int


class CheckTaskResponse(BaseModel):
    title: str
    description: str
    criteria: List[str]


class SkillCard(BaseModel):
    id: int
    name: str
    aliases: List[str]
    specialty: SpecialtyResponse
    region: str
    employer_count: int
    vacancy_count: int
    total_vacancies: int
    sources: List[SkillSource]
    # Required, not optional: the mobile client parses both unconditionally and
    # would crash on null. Every seeded skill has them.
    module_change: ModuleChangeResponse
    check_task: CheckTaskResponse


class MentorReviewResponse(BaseModel):
    id: int
    specialty_code: str
    organization: str
    skill_text: str
    comment: str
    photo_url: Optional[str] = None
    created_at: datetime

    class Config:
        from_attributes = True
