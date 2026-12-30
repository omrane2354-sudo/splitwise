from datetime import datetime
from typing import Literal
from pydantic import BaseModel, Field


class SignupRequest(BaseModel):
    name: str = Field(..., min_length=1, max_length=120)
    email: str = Field(..., min_length=3, max_length=255)
    password: str = Field(..., min_length=6, max_length=128)


class LoginRequest(BaseModel):
    email: str
    password: str


class UserOut(BaseModel):
    id: int
    name: str
    email: str
    model_config = {"from_attributes": True}


class AuthResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    user: UserOut


class GroupCreate(BaseModel):
    name: str = Field(..., min_length=1, max_length=120)
    description: str = Field(default="", max_length=500)


class MemberCreate(BaseModel):
    name: str = Field(..., min_length=1, max_length=120)
    email: str = Field(..., min_length=3, max_length=255)


class MemberOut(BaseModel):
    id: int
    group_id: int
    name: str
    email: str
    user_id: int | None = None
    model_config = {"from_attributes": True}


class CustomSplitInput(BaseModel):
    member_id: int
    amount: float = Field(..., ge=0)


class ExpenseCreate(BaseModel):
    title: str = Field(..., min_length=1, max_length=200)
    amount: float = Field(..., gt=0)
    paid_by_member_id: int
    split_type: Literal["equal", "custom"] = "equal"
    participant_member_ids: list[int] = Field(default_factory=list)
    custom_splits: list[CustomSplitInput] = Field(default_factory=list)


class ExpenseSplitOut(BaseModel):
    member_id: int
    member_name: str
    amount: float


class ExpenseOut(BaseModel):
    id: int
    group_id: int
    title: str
    amount: float
    paid_by_member_id: int
    paid_by_name: str
    split_type: str
    created_at: datetime
    splits: list[ExpenseSplitOut]


class SettlementCreate(BaseModel):
    from_member_id: int
    to_member_id: int
    amount: float = Field(..., gt=0)
    note: str = Field(default="", max_length=300)


class SettlementOut(BaseModel):
    id: int
    group_id: int
    from_member_id: int
    from_member_name: str
    to_member_id: int
    to_member_name: str
    amount: float
    note: str
    created_at: datetime


class MemberBalanceOut(BaseModel):
    member_id: int
    member_name: str
    net_balance: float


class SimplifiedDebtOut(BaseModel):
    from_member_id: int
    from_member_name: str
    to_member_id: int
    to_member_name: str
    amount: float


class GroupBalancesOut(BaseModel):
    balances: list[MemberBalanceOut]
    simplified_debts: list[SimplifiedDebtOut]


class GroupSummaryOut(BaseModel):
    id: int
    name: str
    description: str
    member_count: int
    expense_count: int
    total_spent: float
    created_at: datetime


class GroupDetailOut(BaseModel):
    id: int
    name: str
    description: str
    created_at: datetime
    members: list[MemberOut]
    expenses: list[ExpenseOut]
    settlements: list[SettlementOut]
    balances: list[MemberBalanceOut]
    simplified_debts: list[SimplifiedDebtOut]


class HistoryItemOut(BaseModel):
    kind: Literal["expense", "settlement"]
    id: int
    title: str
    amount: float
    actor_name: str
    target_name: str | None = None
    split_type: str | None = None
    note: str | None = None
    created_at: datetime