"""Deliberately non-exhaustive: mypy must flag it. (Runtime would raise AssertionError.)"""
from typing import Literal, assert_never
from dataclasses import dataclass

@dataclass(frozen=True)
class A: kind: Literal["a"] = "a"
@dataclass(frozen=True)
class B: kind: Literal["b"] = "b"
@dataclass(frozen=True)
class C: kind: Literal["c"] = "c"

def f(x: A | B | C) -> int:
    match x:
        case A(): return 1
        case B(): return 2
        case _ as unreachable:
            assert_never(unreachable)
