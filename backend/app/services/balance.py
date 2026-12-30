from ..models import Expense, GroupMember, Settlement
from ..schemas import MemberBalanceOut, SimplifiedDebtOut


def compute_group_balances(
    members: list[GroupMember],
    expenses: list[Expense],
    settlements: list[Settlement],
) -> tuple[list[MemberBalanceOut], list[SimplifiedDebtOut]]:
    name_by_id = {m.id: m.name for m in members}
    net_cents: dict[int, int] = {m.id: 0 for m in members}

    for exp in expenses:
        if exp.paid_by_member_id in net_cents:
            net_cents[exp.paid_by_member_id] += exp.amount_cents
        for split in exp.splits:
            if split.member_id in net_cents:
                net_cents[split.member_id] -= split.amount_cents

    for st in settlements:
        if st.from_member_id in net_cents:
            net_cents[st.from_member_id] += st.amount_cents
        if st.to_member_id in net_cents:
            net_cents[st.to_member_id] -= st.amount_cents

    balances = [
        MemberBalanceOut(
            member_id=m.id,
            member_name=m.name,
            net_balance=round(net_cents[m.id] / 100.0, 2),
        )
        for m in members
    ]

    creditors = [[mid, bal] for mid, bal in net_cents.items() if bal > 0]
    debtors = [[mid, -bal] for mid, bal in net_cents.items() if bal < 0]
    creditors.sort(key=lambda x: x[1], reverse=True)
    debtors.sort(key=lambda x: x[1], reverse=True)

    simplified: list[SimplifiedDebtOut] = []
    i = j = 0
    while i < len(debtors) and j < len(creditors):
        debtor_id, owe = debtors[i]
        creditor_id, due = creditors[j]
        transfer = min(owe, due)
        if transfer > 0:
            simplified.append(
                SimplifiedDebtOut(
                    from_member_id=debtor_id,
                    from_member_name=name_by_id.get(debtor_id, "Unknown"),
                    to_member_id=creditor_id,
                    to_member_name=name_by_id.get(creditor_id, "Unknown"),
                    amount=round(transfer / 100.0, 2),
                )
            )
        debtors[i][1] -= transfer
        creditors[j][1] -= transfer
        if debtors[i][1] == 0:
            i += 1
        if creditors[j][1] == 0:
            j += 1

    return balances, simplified