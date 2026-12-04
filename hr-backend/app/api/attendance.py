from datetime import datetime
from typing import List, Optional
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session, joinedload
from app.core.database import get_db
from app.models.attendance import AttendanceModel
from app.models.models import Employee
from app.api.auth import get_current_user
from pydantic import BaseModel

router = APIRouter(prefix="/attendance", tags=["Attendance"])


def _require_admin_or_manager(current_user):
  """Raise 403 unless the current user is ADMIN or MANAGER."""
  role = (current_user.role.value
          if hasattr(current_user.role, "value")
          else str(current_user.role))
  if role not in ("ADMIN", "MANAGER"):
    raise HTTPException(
        status_code=status.HTTP_403_FORBIDDEN,
        detail="Only ADMIN and MANAGER can view all staff attendance",
    )
  return role


class AttendanceResponse(BaseModel):
  id: int
  employee_id: str          # UUID stored as String(36)
  employee_name: Optional[str] = None   # full name, always populated
  date: str
  check_in_time: Optional[datetime] = None
  check_out_time: Optional[datetime] = None
  status: str

  class Config:
    from_attributes = True


class AttendanceStatsResponse(BaseModel):
  present: int
  late: int
  absent: int
  total_records: int


class TeamAttendanceResponse(BaseModel):
  """Attendance record enriched with employee info for the management view."""
  id: int
  employee_id: str
  employee_name: str
  employee_email: Optional[str] = None
  position: Optional[str] = None
  department: Optional[str] = None
  role: Optional[str] = None
  date: str
  check_in_time: Optional[datetime] = None
  check_out_time: Optional[datetime] = None
  status: str


class AttendanceMeResponse(BaseModel):
  # ── User info ──────────────────────────────────────────────
  employee_id: str
  first_name: str
  last_name: str
  full_name: str
  email: str
  position: Optional[str] = None
  department: Optional[str] = None
  phone: Optional[str] = None
  role: str
  status: str
  photo_path: Optional[str] = None

  # ── Today's attendance ─────────────────────────────────────
  today_date: str
  today_check_in: Optional[datetime] = None
  today_check_out: Optional[datetime] = None
  today_status: Optional[str] = None

  # ── This month's stats ─────────────────────────────────────
  stats: AttendanceStatsResponse

  class Config:
    from_attributes = True


def _role_str(role) -> str:
  return role.value if hasattr(role, "value") else str(role)


class AttendanceAdminCreate(BaseModel):
  """Payload for admin/manager manually adding an attendance record."""
  employee_id: str
  date: str                              # YYYY-MM-DD
  check_in_time: Optional[str] = None   # HH:MM  (24h)
  check_out_time: Optional[str] = None  # HH:MM  (24h)
  status: str = "PRESENT"               # PRESENT | LATE | ABSENT


@router.post("/admin/add", response_model=TeamAttendanceResponse)
def admin_add_attendance(
    body: AttendanceAdminCreate,
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
  """Admin/Manager manually adds or upserts an attendance record for any employee.

  - If a record for (employee_id, date) already exists it is updated.
  - Times are accepted as 'HH:MM' and combined with the given date.
  - Access: ADMIN and MANAGER only.
  """
  _require_admin_or_manager(current_user)

  # Validate employee exists
  emp = db.query(Employee).filter(Employee.id == body.employee_id).first()
  if not emp:
    raise HTTPException(status_code=404, detail="Employee not found")

  # Validate date
  try:
    record_date = datetime.strptime(body.date, "%Y-%m-%d").date()
  except ValueError:
    raise HTTPException(status_code=422, detail="date must be YYYY-MM-DD")

  def _parse_time(t_str: Optional[str]) -> Optional[datetime]:
    if not t_str:
      return None
    for fmt in ("%H:%M:%S", "%H:%M"):
      try:
        t = datetime.strptime(t_str, fmt).time()
        return datetime.combine(record_date, t)
      except ValueError:
        continue
    raise HTTPException(status_code=422, detail=f"Time '{t_str}' must be HH:MM or HH:MM:SS")

  check_in  = _parse_time(body.check_in_time)
  check_out = _parse_time(body.check_out_time)

  allowed_statuses = {"PRESENT", "LATE", "ABSENT"}
  if body.status.upper() not in allowed_statuses:
    raise HTTPException(
        status_code=422,
        detail=f"status must be one of: {', '.join(allowed_statuses)}"
    )

  # Upsert: update if exists, create otherwise
  existing = (
      db.query(AttendanceModel)
      .filter(
          AttendanceModel.employee_id == body.employee_id,
          AttendanceModel.date == body.date,
      )
      .first()
  )

  if existing:
    existing.check_in_time  = check_in
    existing.check_out_time = check_out
    existing.status         = body.status.upper()
    db.commit()
    db.refresh(existing)
    record = existing
  else:
    record = AttendanceModel(
        employee_id=body.employee_id,
        date=body.date,
        check_in_time=check_in,
        check_out_time=check_out,
        status=body.status.upper(),
    )
    db.add(record)
    db.commit()
    db.refresh(record)

  # Reload with employee relationship for enriched response
  record = (
      db.query(AttendanceModel)
      .options(joinedload(AttendanceModel.employee))
      .filter(AttendanceModel.id == record.id)
      .first()
  )
  emp = record.employee
  role_val = None
  if emp is not None:
    role_val = (emp.role.value if hasattr(emp.role, "value") else str(emp.role))

  return TeamAttendanceResponse(
      id=record.id,
      employee_id=record.employee_id,
      employee_name=(f"{emp.first_name or ''} {emp.last_name or ''}".strip()
                      if emp is not None else "Unknown"),
      employee_email=emp.email if emp is not None else None,
      position=emp.position if emp is not None else None,
      department=(emp.department.name if emp is not None and emp.department else None),
      role=role_val,
      date=record.date,
      check_in_time=record.check_in_time,
      check_out_time=record.check_out_time,
      status=record.status,
  )


@router.get("/me", response_model=AttendanceMeResponse)
def get_my_attendance_info(
    current_user=Depends(get_current_user), db: Session = Depends(get_db)
):
  """Current user's profile + today's attendance + monthly stats.

  Used by the Attendance screen to clearly display who is checking in/out.
  """
  today_str = datetime.now().strftime("%Y-%m-%d")
  month_prefix = datetime.now().strftime("%Y-%m")

  # ── Today's record ──────────────────────────────────────────
  today = (
      db.query(AttendanceModel)
      .filter(
          AttendanceModel.employee_id == current_user.id,
          AttendanceModel.date == today_str,
      )
      .first()
  )

  # ── Monthly stats ───────────────────────────────────────────
  month_records = (
      db.query(AttendanceModel)
      .filter(
          AttendanceModel.employee_id == current_user.id,
          AttendanceModel.date.like(f"{month_prefix}-%"),
      )
      .all()
  )
  present = sum(1 for r in month_records if (r.status or "").upper() == "PRESENT")
  late = sum(1 for r in month_records if (r.status or "").upper() == "LATE")
  absent = sum(1 for r in month_records if (r.status or "").upper() == "ABSENT")

  department_name = None
  if current_user.department is not None:
    department_name = current_user.department.name

  return AttendanceMeResponse(
      employee_id=current_user.id,
      first_name=current_user.first_name or "",
      last_name=current_user.last_name or "",
      full_name=f"{current_user.first_name or ''} {current_user.last_name or ''}".strip(),
      email=current_user.email,
      position=current_user.position,
      department=department_name,
      phone=current_user.phone,
      role=_role_str(current_user.role),
      status=(current_user.status.value
              if hasattr(current_user.status, "value")
              else str(current_user.status or "")),
      photo_path=current_user.photo_path,
      today_date=today_str,
      today_check_in=today.check_in_time if today else None,
      today_check_out=today.check_out_time if today else None,
      today_status=today.status if today else None,
      stats=AttendanceStatsResponse(
          present=present,
          late=late,
          absent=absent,
          total_records=len(month_records),
      ),
  )


def _attendance_dict(r: AttendanceModel) -> dict:
  """Return an attendance record enriched with employee name."""
  emp = r.employee
  name = None
  if emp is not None:
    name = f"{emp.first_name or ''} {emp.last_name or ''}".strip() or None
  return {
      "id":             r.id,
      "employee_id":    r.employee_id,
      "employee_name":  name,
      "date":           r.date,
      "check_in_time":  r.check_in_time,
      "check_out_time": r.check_out_time,
      "status":         r.status,
  }


class EmployeeTodayStatus(BaseModel):
  """One row per active employee — their today record or null if not checked in."""
  employee_id: str
  employee_name: str
  employee_email: Optional[str] = None
  position: Optional[str] = None
  department: Optional[str] = None
  role: Optional[str] = None

  # today record fields — null means employee has not checked in yet
  attendance_id: Optional[int] = None
  check_in_time: Optional[datetime] = None
  check_out_time: Optional[datetime] = None
  today_status: Optional[str] = None   # PRESENT | LATE | ABSENT | null = not_checked_in


class TodayOverviewResponse(BaseModel):
  date: str
  total_employees: int
  present: int
  late: int
  absent: int
  not_checked_in: int
  employees: List[EmployeeTodayStatus]


@router.get("/today-overview", response_model=TodayOverviewResponse)
def get_today_overview(
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
  """Real-time staff roster for today.

  Returns every active employee alongside their attendance record for today
  (or null fields if they haven't checked in yet).
  Access: ADMIN and MANAGER only.
  """
  _require_admin_or_manager(current_user)

  today_str = datetime.now().strftime("%Y-%m-%d")

  # All active employees (exclude resigned / terminated)
  employees = (
      db.query(Employee)
      .options(joinedload(Employee.department))
      .filter(Employee.is_active == True)  # noqa: E712
      .order_by(Employee.first_name, Employee.last_name)
      .all()
  )

  # Index today's attendance records by employee_id for O(1) lookup
  today_records = (
      db.query(AttendanceModel)
      .filter(AttendanceModel.date == today_str)
      .all()
  )
  record_map: dict = {r.employee_id: r for r in today_records}

  present = 0
  late = 0
  absent = 0
  not_checked_in = 0

  result_rows: List[EmployeeTodayStatus] = []
  for emp in employees:
    role_val = (emp.role.value if hasattr(emp.role, "value") else str(emp.role))
    rec = record_map.get(emp.id)

    if rec is None:
      not_checked_in += 1
      today_status = None
    else:
      s = (rec.status or "").upper()
      today_status = s
      if s == "PRESENT":
        present += 1
      elif s == "LATE":
        late += 1
      elif s == "ABSENT":
        absent += 1
      else:
        not_checked_in += 1

    result_rows.append(EmployeeTodayStatus(
        employee_id=emp.id,
        employee_name=f"{emp.first_name or ''} {emp.last_name or ''}".strip(),
        employee_email=emp.email,
        position=emp.position,
        department=(emp.department.name if emp.department else None),
        role=role_val,
        attendance_id=rec.id if rec else None,
        check_in_time=rec.check_in_time if rec else None,
        check_out_time=rec.check_out_time if rec else None,
        today_status=today_status,
    ))

  return TodayOverviewResponse(
      date=today_str,
      total_employees=len(employees),
      present=present,
      late=late,
      absent=absent,
      not_checked_in=not_checked_in,
      employees=result_rows,
  )


@router.get("/all", response_model=List[TeamAttendanceResponse])
def get_all_attendances(
    date_from: Optional[str] = None,   # YYYY-MM-DD
    date_to: Optional[str] = None,     # YYYY-MM-DD
    employee_id: Optional[str] = None,  # filter by employee UUID
    limit: int = 500,
    current_user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
  """Management view: every staff member's attendance with employee info.

  Access: ADMIN and MANAGER only (403 otherwise).
  Filters: date_from, date_to (inclusive), employee_id. Newest first.
  """
  _require_admin_or_manager(current_user)

  query = (
      db.query(AttendanceModel)
      .options(joinedload(AttendanceModel.employee))
  )
  if date_from:
    query = query.filter(AttendanceModel.date >= date_from)
  if date_to:
    query = query.filter(AttendanceModel.date <= date_to)
  if employee_id:
    query = query.filter(AttendanceModel.employee_id == employee_id)

  records = (
      query
      .order_by(AttendanceModel.date.desc(), AttendanceModel.id.desc())
      .limit(max(1, min(limit, 2000)))
      .all()
  )

  result = []
  for r in records:
    emp = r.employee
    role = None
    if emp is not None:
      role = (emp.role.value
              if hasattr(emp.role, "value")
              else str(emp.role))
    result.append(TeamAttendanceResponse(
        id=r.id,
        employee_id=r.employee_id,
        employee_name=(f"{emp.first_name or ''} {emp.last_name or ''}".strip()
                        if emp is not None else "Unknown"),
        employee_email=emp.email if emp is not None else None,
        position=emp.position if emp is not None else None,
        department=(emp.department.name if (emp is not None
                    and emp.department is not None) else None),
        role=role,
        date=r.date,
        check_in_time=r.check_in_time,
        check_out_time=r.check_out_time,
        status=r.status,
    ))
  return result


@router.get("/my", response_model=List[AttendanceResponse])
def get_my_attendances(
    current_user=Depends(get_current_user), db: Session = Depends(get_db)
):
  """The current user's OWN attendance records with their employee name."""
  records = (
      db.query(AttendanceModel)
      .options(joinedload(AttendanceModel.employee))
      .filter(AttendanceModel.employee_id == current_user.id)
      .order_by(AttendanceModel.date.desc())
      .all()
  )
  return [_attendance_dict(r) for r in records]


@router.post("/check-in", response_model=AttendanceResponse)
def check_in(
    current_user=Depends(get_current_user), db: Session = Depends(get_db)
):
  """Record a check-in for the current user. Raises 400 if already checked in today."""
  today_str = datetime.now().strftime("%Y-%m-%d")

  # Check whether the employee has already checked in today
  existing = (
      db.query(AttendanceModel)
      .filter(
          AttendanceModel.employee_id == current_user.id,
          AttendanceModel.date == today_str,
      )
      .first()
  )

  if existing:
    raise HTTPException(
        status_code=400, detail="You have already checked in today"
    )

  db_attendance = AttendanceModel(
      employee_id=current_user.id,
      date=today_str,
      check_in_time=datetime.now(),
      status="PRESENT",
  )
  db.add(db_attendance)
  db.commit()
  db.refresh(db_attendance)
  db_attendance = (
      db.query(AttendanceModel)
      .options(joinedload(AttendanceModel.employee))
      .filter(AttendanceModel.id == db_attendance.id)
      .first()
  )
  return _attendance_dict(db_attendance)


@router.post("/check-out", response_model=AttendanceResponse)
def check_out(
    current_user=Depends(get_current_user), db: Session = Depends(get_db)
):
  """Record a check-out for the current user. Raises 400 if not checked in or already checked out."""
  today_str = datetime.now().strftime("%Y-%m-%d")

  attendance = (
      db.query(AttendanceModel)
      .filter(
          AttendanceModel.employee_id == current_user.id,
          AttendanceModel.date == today_str,
      )
      .first()
  )

  if not attendance:
    raise HTTPException(
        status_code=400, detail="You have not checked in today"
    )

  if attendance.check_out_time:
    raise HTTPException(
        status_code=400, detail="You have already checked out today"
    )

  attendance.check_out_time = datetime.now()
  db.commit()
  db.refresh(attendance)
  attendance = (
      db.query(AttendanceModel)
      .options(joinedload(AttendanceModel.employee))
      .filter(AttendanceModel.id == attendance.id)
      .first()
  )
  return _attendance_dict(attendance)


@router.get("/", response_model=List[AttendanceResponse])
def get_attendances(
    current_user=Depends(get_current_user), db: Session = Depends(get_db)
):
  """Retrieve attendance records. ADMIN/MANAGER see all; STAFF sees only their own."""
  # Compare role value as string to handle both plain strings and RoleEnum
  role = current_user.role.value if hasattr(current_user.role, "value") else current_user.role
  if role in ["ADMIN", "MANAGER"]:
    return db.query(AttendanceModel).all()
  return (
      db.query(AttendanceModel)
      .filter(AttendanceModel.employee_id == current_user.id)
      .all()
  )
