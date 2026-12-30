"""Reproduce the candidate Solidity adapter coverage study with Python 3."""

import csv
import io
import re
from collections import Counter, defaultdict
from pathlib import Path
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parent
PRIMARY = {"ipor", "veda"}


def key(r):
    return tuple(r[k] for k in ("group", "chain", "vault", "transaction", "log_index"))


def fixed(r):
    return r["abi_match"] == "exact" and not re.search(
        r"\[|\bbytes\b|\bstring\b", r["signature"]
    )


def routes(r):
    # Recover the two arrays from the exact ABI encoding of the swapper fuse.
    data = bytes.fromhex(r["raw_calldata"][10:])

    def word(i):
        assert i + 32 <= len(data)
        return int.from_bytes(data[i : i + 32], "big")

    base = word(0)
    field = 4 if r["selector"] in {"0xc674d752", "0x8f605271"} else 3
    inner = base + word(base + field * 32)
    targets = inner + word(inner)
    calls = inner + word(inner + 32)
    assert 0 < word(targets) == word(calls) <= len(data) // 32
    result = []
    for i in range(word(calls)):
        pos = calls + 32 + word(calls + 32 + 32 * i)
        size = word(pos)
        payload = data[pos + 32 : pos + 32 + size]
        assert len(payload) == size
        result.append((word(targets + 32 + 32 * i), payload))
    return result


def family(r):
    m, s = r["module"], r["selector"]
    if r["abi_match"] != "exact":
        return "unresolved"
    if m in {
        "SparkLendSupplyFuse",
        "SparkLendBorrowFuse",
        "SupplyFuseCompoundV3Usdc",
    } or s in {"0x0efe6a8b", "0xd0e30db0", "0x2e1a7d4d"}:
        return "secondary lending/deposits"
    if m in {
        "BurnRequestFeeFuseV2",
        "HyperCoreSendFuse",
        "HyperCoreDepositFuse",
        "HyperCoreMarginFuse",
    } or s in {"0x15a0ea6a", "0x9d574420", "0x3e64ce99"}:
        return "fees, bulk, HyperCore"
    if m in {"CcipCrosschainSupplyFuse", "CcipCrosschainCommandFuse"} or s in {
        "0xc7c7f5b3",
        "0x05921740",
    }:
        return "additional bridges"
    if r["group"] in {"veda", "compatible"}:
        if s in {"0x095ea7b3", "0x87517c45", "0xb460af94", "0x6e553f65", "0xba087652"}:
            return "base"
        if s in {"0x617ba037", "0x69328dec", "0x573ade81"}:
            return "lending"
        if s in {"0x57ecfd28", "0x8e0250ee"}:
            return "CCTP"
        if s == "0x3593564c" and (r["transaction"], r["action_index"]) in router:
            return "V4"
        return "other"
    if m.startswith("SupplyFuseErc4626Market") and fixed(r):
        return "base"
    if re.fullmatch(
        r"(Supply|Borrow|Collateral|Controller)Fuse(Morpho(LiquidityInMarkets)?|AaveV[34]|EulerV2)",
        m,
    ) and fixed(r):
        return "lending"
    if m == "FlashloanFuseMorpho" and s == "0xedc3c229":
        return "callback"
    if (
        m in {"HyperCoreMultiMarketOrderFuse", "HyperCoreOrderFuse"}
        and s == "0x7b91322b"
    ):
        return "orders"
    if "Swapper" in m:
        legs = routes(r)
        if [p[:4].hex() for _, p in legs] == ["095ea7b3", "e21fd0e9"]:
            return "aggregator"
        return "other swaps"
    return "other"


def report(name, ids, matches):
    ok = [k for k in ids if batches[k] and all(matches(r) for r in batches[k])]
    total = Counter(k[1:3] for k in ids)
    count = Counter(k[1:3] for k in ok)
    print(
        f"{name:28} {len(ok):4}/{len(ids)} {len(ok) / len(ids):6.2%}  "
        f"equal-vault {sum(count[k] / v for k, v in total.items()) / len(total):6.2%}  "
        f"all batches {sum(count[k] == v for k, v in total.items())}/{len(total)}"
    )
    return ok


with (ROOT / "veda-router.csv").open() as f:
    router = {
        (r["transaction"], r["action_index"])
        for r in csv.DictReader(f)
        if r["commands"] in {"10", "1004"} and r["actions"] == "060c0f"
    }
with (ROOT / "batches.csv").open() as f:
    ledger = {key(r): int(r["reported_actions"]) for r in csv.DictReader(f)}
batches = {k: [] for k in ledger}
with ZipFile(ROOT / "calls.zip") as z, z.open("all-calls.csv") as f:
    for r in csv.DictReader(io.TextIOWrapper(f)):
        r["family"] = family(r)
        batches[key(r)].append(r)

primary = [k for k in batches if k[0] in PRIMARY]
extra = [k for k in batches if k[0] not in PRIMARY]
assert len(primary) == 3921 and all(
    sum(not r["callback_index"] for r in batches[k]) == ledger[k] for k in primary
)
rows = [r for k in primary for r in batches[k]]
assert len(rows) == 13967
print("Candidate rows:", Counter(r["family"] for r in rows))
print("Fixed:", sum(map(fixed, rows)))
report("fixed only", primary, fixed)
report(
    "fixed + swap envelopes",
    primary,
    lambda r: fixed(r) or "Swapper" in r["module"] or r["family"] == "V4",
)
report(
    "above + flash envelope",
    primary,
    lambda r: fixed(r) or "Swapper" in r["module"] or r["family"] in {"V4", "callback"},
)
included = set()


def covered(r):
    return r["family"] in included


for label in (
    "base",
    "lending",
    "callback",
    "V4",
    "aggregator",
    "orders",
    "CCTP",
    "other swaps",
    "secondary lending/deposits",
    "fees, bulk, HyperCore",
    "additional bridges",
):
    included.add(label)
    ok = report("+ " + label, primary, covered)
    if label in {"CCTP", "additional bridges"}:
        for group in sorted(PRIMARY):
            report(group, [k for k in primary if k[0] == group], covered)
        top = {
            Counter(k[1:3] for k in primary if k[0] == g).most_common(1)[0][0]
            for g in PRIMARY
        }
        report("except #1 in each", [k for k in primary if k[1:3] not in top], covered)
    if label == "additional bridges":
        report("supplemental", extra, covered)
        report(
            "no Permit2 approvals",
            primary,
            lambda r: covered(r) and r["selector"] != "0x87517c45",
        )
        for omitted in sorted(included):
            report(
                "without " + omitted,
                primary,
                lambda r: covered(r) and r["family"] != omitted,
            )
        accepted = set(ok)
        print(
            "Residual batches:",
            Counter(
                tuple(
                    sorted(
                        {
                            r["module"] if k[0] == "ipor" else r["selector"]
                            for r in batches[k]
                            if not covered(r)
                        }
                    )
                )
                for k in primary
                if k not in accepted
            ).most_common(16),
        )


def arg(r, i):
    return int(r["raw_calldata"][10 + 64 * i : 74 + 64 * i], 16)


pairs = defaultdict(set)
amounts = Counter()
for r in rows:
    if r["group"] == "veda" and fixed(r) and r["selector"] == "0x095ea7b3":
        pairs[(r["chain"], r["vault"])].add((r["target"], arg(r, 0)))
        amount = arg(r, 1)
        amounts[
            "reset" if amount == 0 else "max" if amount == 2**256 - 1 else "finite"
        ] += 1
print("ERC20 approvals", amounts)
print(
    "Observed token-spender pairs",
    sum(map(len, pairs.values())),
    "independent sets",
    sum(len({a for a, b in v}) * len({b for a, b in v}) for v in pairs.values()),
)
for selector, indices in {
    "0x6e553f65": [1],
    "0xb460af94": [1, 2],
    "0xba087652": [1, 2],
    "0x617ba037": [2],
    "0x69328dec": [2],
    "0x8e0250ee": [2, 4],
}.items():
    sample = [
        r
        for r in rows
        if r["group"] == "veda" and fixed(r) and r["selector"] == selector
    ]
    print(
        selector,
        "SELF",
        sum(all(arg(r, i) == int(r["vault"], 16) for i in indices) for r in sample),
        len(sample),
    )
p2 = [r for r in rows if r["selector"] == "0x87517c45"]
print(
    "Permit2 max amount and expiry",
    sum(arg(r, 2) == 2**160 - 1 and arg(r, 3) == 2**48 - 1 for r in p2),
    len(p2),
)
ag = [r for r in rows if r["family"] == "aggregator"]
for r in ag:
    (token, approval), (spender, _) = routes(r)
    assert r["selector"] == "0x950ca9fa" and token == arg(r, 1)
    assert len(approval) == 68 and int.from_bytes(approval[4:36], "big") == spender
    assert int.from_bytes(approval[36:], "big") == arg(r, 3)
print("Matching nested approvals", len(ag), Counter(hex(routes(r)[1][0]) for r in ag))
print(
    "Order concentration",
    Counter(r["vault_name"] for r in rows if r["family"] == "orders"),
)
