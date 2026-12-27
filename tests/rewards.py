"""Run the release's offer observer, button handling, comparison and generators without a game client."""
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
src = (root / "release").read_text(encoding="utf-8")
spec = (root / "tests/Rewards.luau").read_text(encoding="utf-8")

def section(a, b):
    i = src.index(a)
    return src[i:src.index(b, i)]

offers = section("-- BEGIN REWARD OFFERS", "-- END AMULET GENERATORS")
for forbidden in ("firesignal", "getconnections", "hookfunction", "hookmetamethod", ".Interactable =", ".Active =", ".Visible =", "ClientRejectAmulet", "ClientAcceptAmulet"):
    assert forbidden not in offers, forbidden
close = section("closePopups = function()", "local function claimHiveSlot")
assert "questionBox.Box.NoButton" not in close and "state.rewardOpen" in close
assert "isAmuletQuestion" in offers
assert "isStickBugTicketQuestion" in offers and "canAnswerStickBugTicket" in offers
assert "not npc.Visible" not in offers
assert src.count("input:questionBox(") == 1, "Only the guarded observer may answer tickets"
assert 'input:questionBox(true, 2, active)' in offers
assert 'text:GetPropertyChangedSignal("Text")' in offers
assert "question and question.Visible or false" not in offers
assert "AMULET_EQUIP_QUESTION" in offers and "STAR_AMULET_HONEY_QUESTION" in offers
assert offers.count('"Equip the new amulet?"') == 1
assert offers.count('"Spend 500 billion honey to guarantee 2 passive abilities?"') == 1
assert offers.count('"Pay 50 Tickets?"') == 1
assert '"Place Petal Planter?"' not in offers
spec = spec.replace("-- INSERT OWNERS", section("-- BEGIN FARM OWNERS", "-- END FARM OWNERS"))
spec = spec.replace("-- INSERT OFFERS", offers)
assert spec.count("-- INSERT CLOSE") == 1
spec = spec.replace("-- INSERT CLOSE", close)
with tempfile.TemporaryDirectory() as tmp:
    path = Path(tmp) / "Rewards.luau"
    path.write_text(spec, encoding="utf-8")
    subprocess.run([sys.argv[1] if len(sys.argv)>1 else "luau", str(path)], check=True, timeout=15)
