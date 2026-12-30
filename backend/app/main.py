from pathlib import Path
from fastapi import Depends, FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from sqlalchemy.orm import Session, joinedload

from .auth import create_access_token, get_current_user, hash_password, verify_password
from .database import Base, engine, get_db
from .models import Expense, ExpenseSplit, Group, GroupMember, Settlement, User
from .schemas import (
    AuthResponse, ExpenseCreate, ExpenseOut, ExpenseSplitOut,
    GroupBalancesOut, GroupCreate, GroupDetailOut, GroupSummaryOut,
    HistoryItemOut, LoginRequest, MemberCreate, MemberOut,
    SettlementCreate, SettlementOut, SignupRequest, UserOut,
)
from .services.balance import compute_group_balances

Base.metadata.create_all(bind=engine)

app = FastAPI(title="Splitwise API", version="1.0.0")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

STATIC_DIR = Path(__file__).resolve().parent / "static"


def _to_cents(amount: float) -> int:
    return int(round(amount * 100))


def _require_group_access(group_id: int, user: User, db: Session) -> Group:
    group = (
        db.query(Group)
        .options(
            joinedload(Group.members),
            joinedload(Group.expenses).joinedload(Expense.splits),
            joinedload(Group.settlements),
        )
        .filter(Group.id == group_id)
        .first()
    )
    if group is None:
        raise HTTPException(status_code=404, detail="Group not found")
    is_member = group.created_by == user.id or any(
        m.user_id == user.id or m.email.lower() == user.email.lower()
        for m in group.members
    )
    if not is_member:
        raise HTTPException(status_code=403, detail="Not a member of this group")
    return group


@app.get("/", include_in_schema=False)
def serve_web_app():
    index_file = STATIC_DIR / "index.html"
    if not index_file.exists():
        return {"message": "API is running! Visit /docs for Swagger UI."}
    return FileResponse(index_file)


@app.get("/manifest.json", include_in_schema=False)
def manifest():
    return FileResponse(STATIC_DIR / "manifest.json", media_type="application/manifest+json")


@app.get("/sw.js", include_in_schema=False)
def service_worker():
    return FileResponse(STATIC_DIR / "sw.js", media_type="application/javascript")


@app.get("/icon.svg", include_in_schema=False)
def app_icon():
    return FileResponse(STATIC_DIR / "icon.svg", media_type="image/svg+xml")


@app.get("/api/health")
def health():
    return {"status": "ok"}


@app.post("/api/auth/signup", response_model=AuthResponse, status_code=201)
def signup(payload: SignupRequest, db: Session = Depends(get_db)):
    email_norm = payload.email.strip().lower()
    if "@" not in email_norm:
        raise HTTPException(status_code=400, detail="Valid email is required")
    if db.query(User).filter(User.email == email_norm).first():
        raise HTTPException(status_code=409, detail="Email already exists")
    user = User(
        name=payload.name.strip(),
        email=email_norm,
        password_hash=hash_password(payload.password),
    )
    db.add(user)
    db.commit()
    db.refresh(user)
    return AuthResponse(
        access_token=create_access_token(user.id, user.email),
        user=UserOut.model_validate(user),
    )


@app.post("/api/auth/login", response_model=AuthResponse)
def login(payload: LoginRequest, db: Session = Depends(get_db)):
    user = db.query(User).filter(User.email == payload.email.strip().lower()).first()
    if not user or not verify_password(payload.password, user.password_hash):
        raise HTTPException(status_code=401, detail="Invalid email or password")
    return AuthResponse(
        access_token=create_access_token(user.id, user.email),
        user=UserOut.model_validate(user),
    )


@app.get("/api/auth/me", response_model=UserOut)
def me(current_user: User = Depends(get_current_user)):
    return UserOut.model_validate(current_user)


@app.get("/api/groups", response_model=list[GroupSummaryOut])
def list_groups(current_user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    groups = (
        db.query(Group)
        .options(joinedload(Group.members), joinedload(Group.expenses))
        .order_by(Group.created_at.desc())
        .all()
    )
    out = []
    for g in groups:
        is_member = g.created_by == current_user.id or any(
            m.user_id == current_user.id or m.email.lower() == current_user.email.lower()
            for m in g.members
        )
        if is_member:
            out.append(
                GroupSummaryOut(
                    id=g.id,
                    name=g.name,
                    description=g.description,
                    member_count=len(g.members),
                    expense_count=len(g.expenses),
                    total_spent=round(sum(e.amount_cents for e in g.expenses) / 100.0, 2),
                    created_at=g.created_at,
                )
            )
    return out


@app.post("/api/groups", response_model=GroupDetailOut, status_code=201)
def create_group(payload: GroupCreate, current_user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    group = Group(
        name=payload.name.strip(),
        description=payload.description.strip(),
        created_by=current_user.id,
    )
    db.add(group)
    db.flush()
    db.add(
        GroupMember(
            group_id=group.id,
            user_id=current_user.id,
            name=current_user.name,
            email=current_user.email,
        )
    )
    db.commit()
    return get_group_detail(group.id, current_user, db)


@app.get("/api/groups/{group_id}", response_model=GroupDetailOut)
def get_group_detail(group_id: int, current_user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    group = _require_group_access(group_id, current_user, db)
    names = {m.id: m.name for m in group.members}
    balances, simplified = compute_group_balances(group.members, group.expenses, group.settlements)
    return GroupDetailOut(
        id=group.id,
        name=group.name,
        description=group.description,
        created_at=group.created_at,
        members=[MemberOut.model_validate(m) for m in group.members],
        expenses=[
            ExpenseOut(
                id=e.id,
                group_id=e.group_id,
                title=e.title,
                amount=round(e.amount_cents / 100.0, 2),
                paid_by_member_id=e.paid_by_member_id,
                paid_by_name=names.get(e.paid_by_member_id, "Unknown"),
                split_type=e.split_type,
                created_at=e.created_at,
                splits=[
                    ExpenseSplitOut(
                        member_id=s.member_id,
                        member_name=names.get(s.member_id, "Unknown"),
                        amount=round(s.amount_cents / 100.0, 2),
                    )
                    for s in e.splits
                ],
            )
            for e in sorted(group.expenses, key=lambda x: x.created_at, reverse=True)
        ],
        settlements=[
            SettlementOut(
                id=s.id,
                group_id=s.group_id,
                from_member_id=s.from_member_id,
                from_member_name=names.get(s.from_member_id, "Unknown"),
                to_member_id=s.to_member_id,
                to_member_name=names.get(s.to_member_id, "Unknown"),
                amount=round(s.amount_cents / 100.0, 2),
                note=s.note,
                created_at=s.created_at,
            )
            for s in sorted(group.settlements, key=lambda x: x.created_at, reverse=True)
        ],
        balances=balances,
        simplified_debts=simplified,
    )


@app.post("/api/groups/{group_id}/members", response_model=MemberOut, status_code=201)
def add_member(group_id: int, payload: MemberCreate, current_user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    group = _require_group_access(group_id, current_user, db)
    name_clean = payload.name.strip()
    email_norm = payload.email.strip().lower()
    if not name_clean:
        raise HTTPException(status_code=400, detail="Username is required")
    if "@" not in email_norm:
        raise HTTPException(status_code=400, detail="Valid email is required")
    for ex in group.members:
        if ex.email.lower() == email_norm or ex.name.strip().lower() == name_clean.lower():
            raise HTTPException(status_code=409, detail="Member already in group")
    linked = db.query(User).filter(User.email == email_norm).first()
    member = GroupMember(
        group_id=group.id,
        user_id=linked.id if linked else None,
        name=name_clean,
        email=email_norm,
    )
    db.add(member)
    db.commit()
    db.refresh(member)
    return MemberOut.model_validate(member)


@app.post("/api/groups/{group_id}/expenses", status_code=201)
def create_expense(group_id: int, payload: ExpenseCreate, current_user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    group = _require_group_access(group_id, current_user, db)
    member_ids = {m.id for m in group.members}
    if payload.paid_by_member_id not in member_ids:
        raise HTTPException(status_code=400, detail="Payer must be in group")
    total_cents = _to_cents(payload.amount)
    splits: list[tuple[int, int]] = []
    if payload.split_type == "equal":
        parts = list(dict.fromkeys(payload.participant_member_ids or list(member_ids)))
        base, rem = divmod(total_cents, len(parts))
        splits = [(mid, base + (1 if idx < rem else 0)) for idx, mid in enumerate(parts)]
    else:
        sum_c = sum(_to_cents(i.amount) for i in payload.custom_splits)
        if abs(sum_c - total_cents) > 1:
            raise HTTPException(status_code=400, detail="Custom splits must equal total amount")
        splits = [(i.member_id, _to_cents(i.amount)) for i in payload.custom_splits if _to_cents(i.amount) > 0]
    exp = Expense(
        group_id=group.id,
        title=payload.title.strip(),
        amount_cents=total_cents,
        paid_by_member_id=payload.paid_by_member_id,
        split_type=payload.split_type,
        created_by=current_user.id,
    )
    db.add(exp)
    db.flush()
    for mid, c in splits:
        db.add(ExpenseSplit(expense_id=exp.id, member_id=mid, amount_cents=c))
    db.commit()
    return {"id": exp.id, "status": "created"}


@app.post("/api/groups/{group_id}/settlements", status_code=201)
def create_settlement(group_id: int, payload: SettlementCreate, current_user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    group = _require_group_access(group_id, current_user, db)
    member_ids = {m.id for m in group.members}
    if payload.from_member_id not in member_ids or payload.to_member_id not in member_ids or payload.from_member_id == payload.to_member_id:
        raise HTTPException(status_code=400, detail="Invalid settlement members")
    st = Settlement(
        group_id=group.id,
        from_member_id=payload.from_member_id,
        to_member_id=payload.to_member_id,
        amount_cents=_to_cents(payload.amount),
        note=payload.note.strip(),
        created_by=current_user.id,
    )
    db.add(st)
    db.commit()
    return {"id": st.id, "status": "recorded"}


@app.get("/api/groups/{group_id}/balances", response_model=GroupBalancesOut)
def get_balances(group_id: int, current_user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    group = _require_group_access(group_id, current_user, db)
    balances, simplified = compute_group_balances(group.members, group.expenses, group.settlements)
    return GroupBalancesOut(balances=balances, simplified_debts=simplified)


@app.get("/api/groups/{group_id}/history", response_model=list[HistoryItemOut])
def get_history(group_id: int, current_user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    group = _require_group_access(group_id, current_user, db)
    names = {m.id: m.name for m in group.members}
    items: list[HistoryItemOut] = []
    for e in group.expenses:
        items.append(HistoryItemOut(
            kind="expense", id=e.id, title=e.title, amount=round(e.amount_cents / 100.0, 2),
            actor_name=names.get(e.paid_by_member_id, "Unknown"), split_type=e.split_type, created_at=e.created_at,
        ))
    for s in group.settlements:
        items.append(HistoryItemOut(
            kind="settlement", id=s.id, title="Settlement", amount=round(s.amount_cents / 100.0, 2),
            actor_name=names.get(s.from_member_id, "Unknown"), target_name=names.get(s.to_member_id, "Unknown"),
            note=s.note, created_at=s.created_at,
        ))
    items.sort(key=lambda x: x.created_at, reverse=True)
    return items


@app.delete("/api/groups/{group_id}/expenses/{expense_id}", status_code=200)
def delete_expense(group_id: int, expense_id: int, current_user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    group = _require_group_access(group_id, current_user, db)
    exp = db.query(Expense).filter(Expense.id == expense_id, Expense.group_id == group.id).first()
    if not exp:
        raise HTTPException(status_code=404, detail="Expense not found")
    db.delete(exp)
    db.commit()
    return {"status": "deleted"}


@app.delete("/api/groups/{group_id}/settlements/{settlement_id}", status_code=200)
def delete_settlement(group_id: int, settlement_id: int, current_user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    group = _require_group_access(group_id, current_user, db)
    st = db.query(Settlement).filter(Settlement.id == settlement_id, Settlement.group_id == group.id).first()
    if not st:
        raise HTTPException(status_code=404, detail="Settlement not found")
    db.delete(st)
    db.commit()
    return {"status": "deleted"}
