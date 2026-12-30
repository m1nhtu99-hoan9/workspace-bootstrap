"""Before/after: dict + Optional soup versus a tagged union. Run: python ex1_before_after.py"""
from datetime import datetime, timezone
from typing import Annotated, Any, Literal, assert_never

from pydantic import BaseModel, ConfigDict, Field, TypeAdapter, ValidationError


# ---------- BEFORE: imperative, stringly-typed, illegal states representable ----------
def describe_before(t: dict[str, Any]) -> str:
    status = t.get("status")
    if status == "pending":
        return "waiting"
    elif status == "settled":
        if t.get("settled_at") is not None:
            return f"settled at {t['settled_at']}"
        return "settled (when? unknown)"          # illegal state leaks into behaviour
    elif status == "failed":
        return "failed: " + (t.get("reason") or "no reason")  # silent default
    return "unknown"                                # silent fallback hides bad input


# ---------- AFTER: tagged union, frozen, parsed once at the boundary ----------
class _Frozen(BaseModel):
    model_config = ConfigDict(frozen=True, extra="forbid")


class Pending(_Frozen):
    status: Literal["pending"]


class Settled(_Frozen):
    status: Literal["settled"]
    settled_at: datetime


class Failed(_Frozen):
    status: Literal["failed"]
    reason: str


type Transfer = Annotated[Pending | Settled | Failed, Field(discriminator="status")]
transfer_adapter: TypeAdapter[Pending | Settled | Failed] = TypeAdapter(Transfer)


def describe(t: Pending | Settled | Failed) -> str:
    match t:
        case Pending():
            return "waiting"
        case Settled(settled_at=at):
            return f"settled at {at.isoformat()}"
        case Failed(reason=why):
            return f"failed: {why}"
        case _ as unreachable:
            assert_never(unreachable)


if __name__ == "__main__":
    raw_ok = {"status": "settled", "settled_at": "2026-10-18T10:00:00+00:00"}
    print(describe(transfer_adapter.validate_python(raw_ok)))

    # Illegal state is rejected at the boundary, loudly, with a precise error:
    for bad in ({"status": "settled"}, {"status": "refunded"}, {"status": "failed", "reason": "x", "oops": 1}):
        try:
            transfer_adapter.validate_python(bad)
        except ValidationError as e:
            print(e.errors()[0]["type"], "|", e.errors()[0]["loc"])

    # frozen: mutation fails
    s = Settled(status="settled", settled_at=datetime(2026, 10, 18, tzinfo=timezone.utc))
    try:
        s.status = "pending"  # type: ignore[assignment]
    except ValidationError as e:
        print(e.errors()[0]["type"])
    print(describe_before({"status": "settled"}))  # the "before" accepts an illegal state
