from datetime import datetime
from typing import List
from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel
from sqlalchemy.orm import Session, joinedload

from app.core.database import get_db
from app.models.leave import LeaveModel, LeaveStatus
from app.schemas.leave import LeaveCreate, LeaveResponse
from app.models.models import Employee
from app.api.auth import get_current_user

router = APIRouter(prefix="/leaves", tags=["Leaves"], redirect_slashes=False)


def _enrich(leave: LeaveModel) -> dict:
    """Convert a LeaveModel ORM object into a dict that matches LeaveResponse,
    including denormalised employee fields for full transparency."""
    emp: Employee = leave.employee
    full_name = None
    email = None
    position = None
    role = None
    if emp is not None:
        full_name = f"{emp.first_name or ''} {emp.last_name or ''}".strip() or None
        email = emp.email
        position = emp.position
        role = (emp.role.value if hasattr(emp.role, "value") else str(emp.role))

    return {
        "id":                  leave.id,
        "employee_id":         leave.employee_id,
        "employee_full_name":  full_name,
        "employee_email":      email,
        "employee_position":   position,
        "employee_role":       role,
        "leave_type":          leave.leave_type,
        "leave_type_id":       leave.leave_type_id,
        "start_date":          leave.start_date,
        "end_date":            leave.end_date,
        "reason":              leave.reason,
        "status":              leave.status.value if hasattr(leave.status, "value") else leave.status,
        "created_at":          leave.created_at,
    }


# ---- API Endpoints ----

@router.get("/stats")
def get_leave_stats(
    current_user: dict = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get leave request counts by status (ADMIN/MANAGER see all / STAFF sees own only)."""
    role = current_user.role.value if hasattr(current_user.role, "value") else current_user.role
    if role in ["ADMIN", "MANAGER"]:
        query = db.query(LeaveModel)
    else:
        query = db.query(LeaveModel).filter(
            LeaveModel.employee_id == current_user.id
        )

    total    = query.count()
    pending  = query.filter(LeaveModel.status == LeaveStatus.PENDING).count()
    approved = query.filter(LeaveModel.status == LeaveStatus.APPROVED).count()
    rejected = query.filter(LeaveModel.status == LeaveStatus.REJECTED).count()

    return {
        "total":    total,
        "pending":  pending,
        "approved": approved,
        "rejected": rejected,
    }

class LeaveStatusUpdate(BaseModel):
    status: str  # "APPROVED" or "REJECTED"


# ---- API Endpoints ----

@router.post("", response_model=LeaveResponse, status_code=status.HTTP_201_CREATED)
def create_leave_request(
    leave: LeaveCreate,
    current_user: dict = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Create a new leave request for the current user. Status defaults to PENDING."""
    db_leave = LeaveModel(
        leave_type=leave.leave_type,
        start_date=leave.start_date,
        end_date=leave.end_date,
        reason=leave.reason,
        employee_id=current_user.id,
        status=LeaveStatus.PENDING
    )
    db.add(db_leave)
    db.commit()
    db.refresh(db_leave)
    # Reload with employee relationship
    db_leave = (
        db.query(LeaveModel)
        .options(joinedload(LeaveModel.employee))
        .filter(LeaveModel.id == db_leave.id)
        .first()
    )
    return _enrich(db_leave)


@router.get("", response_model=List[LeaveResponse])
def get_leave_requests(
    current_user: dict = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Retrieve leave requests with employee info. ADMIN/MANAGER see all; STAFF sees only their own."""
    role = current_user.role.value if hasattr(current_user.role, "value") else current_user.role
    query = db.query(LeaveModel).options(joinedload(LeaveModel.employee))
    if role not in ["ADMIN", "MANAGER"]:
        query = query.filter(LeaveModel.employee_id == current_user.id)
    leaves = query.order_by(LeaveModel.created_at.desc()).all()
    return [_enrich(l) for l in leaves]


@router.patch("/{leave_id}/status", response_model=LeaveResponse)
def update_leave_status(
    leave_id: str,
    body: LeaveStatusUpdate,
    current_user: dict = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """
    ADMIN/MANAGER approve or reject a leave request. Returns enriched record.
    """
    role = current_user.role.value if hasattr(current_user.role, "value") else current_user.role
    if role not in ["ADMIN", "MANAGER"]:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Only ADMIN or MANAGER can update leave status"
        )

    allowed = {s.value for s in LeaveStatus} - {"PENDING"}
    if body.status.upper() not in allowed:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail=f"Status must be one of: {', '.join(allowed)}"
        )

    db_leave = (
        db.query(LeaveModel)
        .options(joinedload(LeaveModel.employee))
        .filter(LeaveModel.id == leave_id)
        .first()
    )
    if not db_leave:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Leave request not found")

    db_leave.status = LeaveStatus(body.status.upper())
    db.commit()
    db.refresh(db_leave)
    # Reload with fresh relationship
    db_leave = (
        db.query(LeaveModel)
        .options(joinedload(LeaveModel.employee))
        .filter(LeaveModel.id == leave_id)
        .first()
    )
    return _enrich(db_leave)
