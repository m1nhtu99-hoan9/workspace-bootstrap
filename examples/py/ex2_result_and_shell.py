"""Result-style returns, pure core / imperative shell, comprehensions. Python 3.12+ syntax."""
from dataclasses import dataclass
from decimal import Decimal, InvalidOperation
from typing import Literal, assert_never


@dataclass(frozen=True, slots=True)
class Ok[T]:
    value: T
    tag: Literal["ok"] = "ok"


@dataclass(frozen=True, slots=True)
class Err[E]:
    error: E
    tag: Literal["err"] = "err"


type Result[T, E] = Ok[T] | Err[E]


@dataclass(frozen=True, slots=True)
class BadAmount:
    raw: str


def parse_amount(raw: str) -> Result[Decimal, BadAmount]:
    try:
        d = Decimal(raw)
    except InvalidOperation:
        return Err(BadAmount(raw))
    return Ok(d) if d > 0 else Err(BadAmount(raw))


def total(amounts: list[str]) -> Result[Decimal, BadAmount]:
    """Pure core: no I/O, no clock, no globals."""
    parsed = [parse_amount(a) for a in amounts]
    for p in parsed:           # first error wins; a loop is clearer than a clever reduce here
        if isinstance(p, Err):
            return p
    return Ok(sum((p.value for p in parsed if isinstance(p, Ok)), Decimal(0)))


def main(argv: list[str]) -> int:
    """Imperative shell: reads input, calls the core, decides exit codes."""
    match total(argv):
        case Ok(value=v):
            print(f"total={v}")
            return 0
        case Err(error=BadAmount(raw=r)):
            print(f"bad amount: {r!r}")
            return 2
        case _ as unreachable:
            assert_never(unreachable)


if __name__ == "__main__":
    print(main(["10.50", "2"]))
    print(main(["10.50", "abc"]))
    # comprehension / itertools where clearer
    from itertools import groupby
    rows = [("a", 1), ("a", 2), ("b", 5)]
    print({k: sum(v for _, v in g) for k, g in groupby(rows, key=lambda r: r[0])})
