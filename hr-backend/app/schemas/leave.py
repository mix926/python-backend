from datetime import datetime, date
from typing import Optional
from pydantic import BaseModel


class LeaveBase(BaseModel):
    leave_type: str
    leave_type_id: Optional[str] = None  # Link to structured LeaveType
    start_date: date
    end_date: date
    reason: Optional[str] = None


class LeaveCreate(LeaveBase):
    pass


class LeaveResponse(LeaveBase):
    id: str
    employee_id: str
    employee_full_name: Optional[str] = None   # always populated via JOIN
    employee_email: Optional[str] = None
    employee_position: Optional[str] = None
    employee_role: Optional[str] = None
    status: str
    created_at: datetime

    class Config:
        # ខ្មែរ: Pydantic v2 ប្រើ from_attributes ជំនួស orm_mode
        from_attributes = True
